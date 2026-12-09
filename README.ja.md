# Build Scout

作り始める**前に**既存実装を調査し、その調査を「判断」と「実装計画」に変える Agent Skill（Claude Code / Codex の SKILL.md 形式）です。

企画を渡すと、既存実装（OSS / GitHub / SDK / API / CLI / MCP Server / SaaS / 類似プロダクト）を調査し、**Adopt / Fork / Compose / Build** を判断して、コーディングエージェントがそのまま着手できる実装計画まで出します。完成品だけでなく、部品も探します。

[English README](README.md)

## なぜ使うのか

- **車輪の再発明を避ける** — 完成品だけでなく、再利用できる部品も含めて既存の選択肢を先に確認する。
- **スター数より要件適合** — 候補は要件適合・保守状況・ライセンス・商用利用リスクで評価する。人気では選ばない。
- **読み取り専用で安全** — ワークフロー全体が読み取り専用。人間の承認なしに、外部コードを clone / fork / install / 実行することはない。

## 仕組み

- **Step 0 — 前提確認**: 同梱ヘルパーで `gh` の認証と rate limit を確認する。
- **Step 1 — 要件整理**: 企画を要件スキーマ（必須機能、技術要件、制約、データの機微度、商用利用の有無）へ構造化し、完成品／部品／境界の3層で探索クエリを立てる。
- **Step 2 — 既存実装の探索**: GitHub のリポジトリ検索、コード検索（部品用）、Web検索（SaaS / API / SDK / 料金 / ToS）、接続されていれば MCP レジストリで候補を集める。
- **Step 3 — 候補の比較**: 有力候補をヘルパーで計測し、8軸のルーブリック（要件適合、保守、ライセンス、更新状況、コード品質、コミュニティ、商用利用可否、セキュリティ）で比較する。ライセンスは商用利用リスクへ翻訳する（ライセンスなし＝「自由」ではなく「利用不可」）。
- **Step 4 — 最終判断**: Adopt / Fork / Compose / Build を理由つきで1つ選ぶ。自作（Build）を選ぶ場合も参考実装を必ず提示する。
- **Step 5 — 実装計画**: コーディングエージェントがそのまま着手できる粒度で書く（ステップ、触るファイル、受入基準、検証、承認ポイント）。
- **Step 6 — 出力**: 固定の6項目（①結論 ②比較表 ③採用しない理由 ④再利用範囲 ⑤自作範囲 ⑥実装計画）で出す。

## インストール

このリポジトリを skills ディレクトリへ clone して配置します。

```bash
# Claude Code
git clone https://github.com/masamasaking/build-scout.git ~/.claude/skills/build-scout

# Codex
git clone https://github.com/masamasaking/build-scout.git ~/.agents/skills/build-scout
```

前提: 同梱ヘルパーが使う [`gh`](https://cli.github.com/) CLI（認証済み）と `jq`。

## 使い方

エージェントに自然文で頼みます。例:

- 「build-scout で \<企画\> を調べて」
- 「作る前に既存を調べて」
- 「これ自作すべき？ 既存ある？」

同梱ヘルパー（`bin/buildscout.sh`）は読み取り専用で、直接実行もできます。

```bash
bin/buildscout.sh doctor                      # gh の認証・接続状態を確認
bin/buildscout.sh search "<クエリ>" [件数]    # リポジトリ検索（完成品・ライブラリ）
bin/buildscout.sh code   "<クエリ>" [件数]    # コード検索（部品：関数/モジュール）
bin/buildscout.sh probe  <owner/repo>         # 1リポジトリの評価用メタデータを JSON で返す
```

## 安全性

Build Scout は**読み取り専用**です。次を自動では行いません。

- clone / fork / install
- 外部コードの実行
- Issue / Pull Request の作成
- Push / Merge / リポジトリへの書き込み

ローカルでのブランチ作成・コミット・テスト・新規ファイル作成は自律して行います。それを超える操作は、実装計画の中で「承認ポイント」として明示し、人間が承認します。

## リポジトリ構成

```
SKILL.md                    # スキル本体（手順・基本思想・落とし穴）
bin/buildscout.sh           # 読み取り専用の GitHub 探索ヘルパー（gh + jq）
references/
  requirements-schema.md    # 企画の構造化スキーマと探索クエリの立て方
  evaluation-rubric.md      # 比較8軸・ライセンス評価・判断マトリクス
  providers.md              # 探索 Provider の設計と拡張ポイント
  output-template.md        # 出力6項目のテンプレ
```

## ライセンス

MIT — [LICENSE](LICENSE) を参照。
