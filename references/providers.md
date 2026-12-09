# 探索Provider設計（拡張ポイント）

Build Scout は「探索元（Provider）」を差し替え・追加できる形にしておく。MVPは最小構成。
**Providerを増やすときも、読み取り専用（§7）と承認境界（§8）は絶対に緩めない。**

## Provider インターフェイス（概念）

各Providerは「クエリを受け取り、候補（種別付き）を返す」だけ。判断はしない。

```
provider(query, kind) -> [ {type, name, url, signals...} ]
```

`signals` は評価ルーブリックの軸に対応する一次データ（stars, pushed, license, ...）。
候補の**判断・比較は Build Scout 本体が一括で行う**（Providerは材料の収集に徹する）。

## MVP Provider（実装済み）

| Provider | 実体 | 用途 | 状態 |
|---|---|---|---|
| github-repos | `bin/buildscout.sh search` | 完成品・ライブラリの発見 | ✅ |
| github-code  | `bin/buildscout.sh code`   | 部品（関数/モジュール）の発見 | ✅ |
| github-probe | `bin/buildscout.sh probe`  | 候補の評価用メタデータ取得 | ✅ |
| web-search   | 組込みの WebSearch / WebFetch | SaaS・API・SDK・MCP・料金/ToS の確認 | ✅（本体ツール） |
| mcp-registry | `mcp__mcp-registry__*`（接続時） | MCP Server 候補の発見 | ○（任意・接続時のみ） |

- GitHub 系は `gh` の認証済みトークンを使う。GETのみ。
- SaaS/API/SDK は GitHub に無いことが多い → **必ず web-search を併用**する。料金・レート制限・ToS・データ処理契約はWebで一次情報を取る。

## RepoScout の扱い（要件6）

RepoScout は近縁OSSだが**MVPの必須要件にしない**。「利用価値が確認できた場合のみ」Providerとして追加する。
追加する前に、次を確認して記録する（未監査OSSの導入に当たるため §8 で承認必須）：

- ライセンス（商用/社内利用に適合するか）
- 保守状況（活発か、archived でないか）
- 依存関係（依存の量・鮮度・怪しい依存の有無）
- 外部通信（どこへ何を送るか。送信先の妥当性）
- セキュリティ（既知脆弱性、認証情報の扱い、実行時権限）

> 注意（実測 2026-07-18）: GitHub上の "RepoScout" 系リポジトリはスター一桁の小規模forkが多く、
> ライセンス欠落（NONE）も混在する。採用検討時は必ず個別に `probe` して現物を確認する。

確認を通過し、かつ本人承認が得られた場合のみ、`providers.md` にProvider行を追加し、
`bin/` に薄いアダプタ（GETのみ）を足す。**それまではドキュメント上の拡張ポイントに留める**。

## 将来のProvider候補（未実装・アイデア置き場）

- パッケージレジストリ（npm/PyPI/crates）— 部品探索の精度向上
- Awesome-list 走査 — キュレーション済み候補の一次ソース
- 自分の組織・ワークスペースの資産レジストリ — **車輪の再発明防止に直結**。自分の組織・ワークスペース内に既存実装があれば最優先で再利用

いずれも入れる時は Provider インターフェイス（材料収集のみ・読み取り専用）を守る。
