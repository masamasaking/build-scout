#!/usr/bin/env bash
# buildscout.sh — Build Scout の読み取り専用 GitHub 探索ヘルパー
#
# 原則: GET のみ。リポジトリへの書き込み・clone・fork・install・実行は一切しない。
#        gh api は既定で GET。本スクリプトは -X POST/PUT/PATCH/DELETE を使わない。
#
# 使い方:
#   buildscout.sh search "<query>" [limit]     # リポジトリ検索（既定 limit=10）
#   buildscout.sh code   "<query>" [limit]      # コード検索（部品探索用・既定 limit=10）
#   buildscout.sh probe  <owner/repo>           # 1リポジトリの評価用メタデータを JSON で返す
#   buildscout.sh doctor                        # gh の認証・接続状態を確認
#
# 出力は JSON（jq 整形）。probe は評価ルーブリック（references/evaluation-rubric.md）の
# 各軸に対応するフィールドを埋める。判断は行わない（材料の収集のみ）。

set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

command -v gh  >/dev/null 2>&1 || die "gh CLI が見つかりません（brew install gh）"
command -v jq  >/dev/null 2>&1 || die "jq が見つかりません（brew install jq）"

cmd="${1:-}"; shift || true

case "$cmd" in
  doctor)
    if ! status=$(gh auth status 2>&1); then
      echo "$status"
      # gh はトークン検証をネットワーク越しに行うため、サンドボックスでネットが遮断されていると
      # 認証切れと区別できない「token is invalid」を出す。到達性を直接見て切り分ける（Codex 実行時に頻出）。
      if ! curl -sS -m 5 -o /dev/null https://api.github.com 2>/dev/null; then
        die "gh がネットワークに到達できません。Codex サンドボックス内なら escalated 実行を承認するか、
       セッションを \`codex -c sandbox_workspace_write.network_access=true\` で起動してください（認証切れではありません）"
      fi
      die "gh 未認証です（gh auth login）"
    fi
    echo "$status"
    echo "---"
    gh api rate_limit --jq '{core: .resources.core, search: .resources.search}'
    ;;

  search)
    q="${1:-}"; [ -n "$q" ] || die "検索クエリを指定してください"
    limit="${2:-10}"
    # 完成品リポジトリの探索。判断材料になる列だけを返す。
    gh search repos "$q" --limit "$limit" \
      --json fullName,description,stargazersCount,updatedAt,language,license,url \
      --jq 'sort_by(-.stargazersCount) | map({
              repo: .fullName,
              stars: .stargazersCount,
              updated: .updatedAt,
              lang: .language,
              license: (.license.key // "unknown"),
              desc: (.description // ""),
              url: .url
            })'
    ;;

  code)
    q="${1:-}"; [ -n "$q" ] || die "コード検索クエリを指定してください"
    limit="${2:-10}"
    # 「部品として使える」実装を探すためのコード検索。
    gh search code "$q" --limit "$limit" \
      --json repository,path,url \
      --jq 'map({repo: .repository.fullName, path: .path, url: .url}) | unique_by(.repo)'
    ;;

  probe)
    repo="${1:-}"; [ -n "$repo" ] || die "owner/repo を指定してください"
    [[ "$repo" == */* ]] || die "owner/repo 形式で指定してください（例: cli/cli）"

    # 基本メタ（1コール）
    base=$(gh api "repos/$repo" 2>/dev/null) || die "リポジトリが見つからない/非公開: $repo"

    # ライセンス（SPDX id を優先）
    license=$(echo "$base" | jq -r '.license.spdx_id // .license.key // "NONE"')

    # 最新リリース（無ければ null）。404時に error 本文を stdout へ出す gh 版があるため、
    # .tag_name を持つ正当なオブジェクトのときだけ値を採る（error オブジェクトは弾く）。
    rel=$(gh api "repos/$repo/releases/latest" 2>/dev/null || true)
    rel_tag=$(printf '%s' "$rel" | jq -r 'if type=="object" and .tag_name then .tag_name else "null" end' 2>/dev/null | head -1)
    rel_date=$(printf '%s' "$rel" | jq -r 'if type=="object" and .published_at then .published_at else "null" end' 2>/dev/null | head -1)
    [ -z "$rel_tag" ] && rel_tag="null"
    [ -z "$rel_date" ] && rel_date="null"

    # 直近90日のコミット有無（freshness の一次シグナル。100件で頭打ち＝「≥」表記）
    since=$(date -v-90d +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -d '90 days ago' +%Y-%m-%dT%H:%M:%SZ)
    commits90=$(gh api "repos/$repo/commits?since=$since&per_page=100" --jq 'length' 2>/dev/null || echo 0)

    # オープン Issue（open_issues_count は PR を含むので参考値として明示）
    jq -n \
      --argjson base "$base" \
      --arg license "$license" \
      --arg rel_tag "$rel_tag" \
      --arg rel_date "$rel_date" \
      --arg commits90 "$commits90" \
      --arg since "$since" \
      '{
        repo:           $base.full_name,
        desc:           ($base.description // ""),
        homepage:       ($base.homepage // ""),
        language:       ($base.language // "unknown"),
        stars:          $base.stargazers_count,
        forks:          $base.forks_count,
        watchers:       $base.subscribers_count,
        open_issues_and_prs: $base.open_issues_count,
        created:        $base.created_at,
        pushed:         $base.pushed_at,
        archived:       $base.archived,
        disabled:       $base.disabled,
        is_fork:        $base.fork,
        license_spdx:   $license,
        latest_release: (if $rel_tag == "null" then null else {tag: $rel_tag, date: $rel_date} end),
        commits_since:  $since,
        commits_last_90d: ($commits90 | tonumber),
        commits_note:   "100件で頭打ち。100なら「90日で≥100コミット」の意味"
      }'
    ;;

  ""|-h|--help|help)
    sed -n '2,20p' "$0"
    ;;

  *)
    die "未知のサブコマンド: $cmd（search|code|probe|doctor）"
    ;;
esac
