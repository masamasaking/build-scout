---
name: build-scout
description: 新しい企画を渡すと、既存実装（OSS/GitHub/SDK/API/CLI/MCP Server/SaaS/類似プロダクト）を調査し、Adopt/Fork/Compose/Build を判断して、Claude Code や Codex がそのまま着手できる実装計画まで出す共通Skill。「作る前に既存を調べて」「これ自作すべき？既存ある？」「車輪の再発明を避けたい」「Build Scoutで」「既存実装を調査して作り方を決めて」と言われたら使う。完成品だけでなく部品も探す。読み取り専用（clone/fork/install/実行はしない）。
---

# Build Scout — 既存実装を確認した上で最も合理的な作り方を選ぶ

## これは何か

企画を渡されたら、**作り始める前に既存実装を調べ、最も合理的な作り方を1つ推奨する**Skill。
目的はOSSを探すことではない。目的は **Adopt / Fork / Compose / Build** を判断し、実装担当（Claude Code / Codex）へそのまま渡せる形にすること。

独立した共通Skillとして単体で動く。特定の内部基盤には依存しない。

## 基本思想（判断に迷ったらここに戻る）

- 車輪の再発明を避ける／OSS利用を目的化しない
- 既存実装を確認した上で最適解を選ぶ（完成品だけでなく**部品**も探す）
- **スター数より要件適合**を重視する／保守コストも評価する
- 商用利用リスク・セキュリティを確認する
- **不明なことは推測しない**（埋められない要件は `未確認` と書き、必要なら1回だけ本人に確認）

## 読み取り専用（絶対制約・要件7/8）

MVPは読み取り専用。次を**自動でしない**：clone / fork / install / 実行 / Issue作成 / PR / Push / Merge / リポジトリ書き込み。
**人間承認なしに外部コードを実行しない。**

自律してよいのは: ローカルでのBranch作成・Commit・テスト・新規ファイル作成。
承認必須は: 外部コード実行・未監査OSS導入・Push・PR・Merge・外部公開（→ 実装計画の承認ポイントに明記する）。

## 手順

### Step 0. 前提確認
`bin/buildscout.sh doctor` で gh 認証と rate limit を確認する。未認証なら本人に `gh auth login` を促す（本Skillが勝手にログインしない）。

**Codex で実行している場合**: サンドボックスは既定でネットワークが遮断されており、`gh` は「token is invalid」に見える形で失敗する（認証切れではない）。`doctor` がネットワーク到達不能を報告したら、escalated 実行の承認を求める、または本人に `codex -c sandbox_workspace_write.network_access=true` での起動を促す。**勝手に `gh auth login` を実行しない**。

### Step 1. 要件整理
企画を `references/requirements-schema.md` のスキーマへ構造化する。`must_have` と `tech` から**完成品/部品/境界**の3層で探索クエリを立てる。**部品クエリを必ず立てる**。

### Step 2. 既存実装の探索
Providerを使って候補を集める（`references/providers.md`）。材料収集に徹し、ここでは判断しない。
- 完成品・ライブラリ: `bin/buildscout.sh search "<クエリ>" [件数]`
- 部品（関数/モジュール）: `bin/buildscout.sh code "<クエリ>" [件数]`
- SaaS / API / SDK / MCP / 料金・ToS: **WebSearch / WebFetch を併用**（GitHubに無い対象が多い。一次情報を取る）
- MCPレジストリが接続されていれば `mcp__mcp-registry__*` でMCP Server候補も見る

### Step 3. 候補の比較（最低3件）
有力候補を `bin/buildscout.sh probe <owner/repo>` で計測し、`references/evaluation-rubric.md` の8軸で比較する。
**種別（OSS/SDK/API/CLI/MCP/SaaS/類似）を必ず分類**。**コード品質は主要ファイルを実際に読んで評価**（スター数で代用しない）。ライセンスは同ファイルの表で商用リスクへ翻訳する（NONE=原則利用不可）。

### Step 4. 最終判断
`evaluation-rubric.md` の判断マトリクスで Adopt / Fork / Compose / Build を1つ選ぶ。
**Buildを選ぶ場合も参考実装・設計を必ず提示**する。迷ったら網羅でなく推奨1つ＋次点と理由。

### Step 5. 実装計画
Claude Code / Codex がそのまま着手できる粒度で書く（ステップ・触るファイル・受入基準・検証・承認ポイント）。

### Step 6. 出力
`references/output-template.md` の6項目（①結論 ②比較表 ③採用しない理由 ④再利用範囲 ⑤自作範囲 ⑥実装計画）をこの順で出す。
成果物はSkill本体の外（対象事業フォルダ or scratchpad）に置く。末尾に「外部コードは未実行」と明記する。

## 参照ファイル
- `references/requirements-schema.md` — 企画の構造化スキーマ／探索クエリの立て方
- `references/evaluation-rubric.md` — 比較8軸・ライセンス評価・判断マトリクス
- `references/output-template.md` — 出力6項目のテンプレ
- `references/providers.md` — Provider設計・RepoScout導入ゲート・拡張ポイント
- `bin/buildscout.sh` — 読み取り専用 gh ヘルパー（search / code / probe / doctor）

## 落とし穴
- GitHubに無い＝存在しない、ではない。SaaS/API/SDKはWebで探す。
- スター数の罠。小規模でも要件適合・保守健全なら本命になりうる（逆も然り）。
- `open_issues_and_prs` は PR を含む参考値。`archived`/`disabled`/`is_fork` を必ず見る。
- ライセンス NONE は「自由」ではなく「利用不可（デフォルト著作権）」。
- 商用（クライアント納品）案件では GPL/AGPL/NONE を Adopt/Fork で推さない。
- 自分のワークスペース内の既存資産レジストリに同等物が無いか先に一瞥する（最強の再発明防止）。
