# Reference

&nbsp; [English](../reference.md)

このドキュメントは、現行ワークフローの主要なユーザー向け関数、補助の関数、スモークテストを要約したものです。

MATLAB ファイル内のヘルプ（`help <関数名>`）を置き換えるものではありません。

## 主な入口

### `main_run_pipeline.m`
- 単一検索の入口
- ユーザーが編集するパラメータのみを置く
- `run_pipeline(...)` を呼ぶ

### `main_run_batch.m`
- 複数機関のバッチ実行の入口
- レビュー済みの機関リスト CSV で実行する
- `prepareList=true` で候補 CSV の準備もできる

### `src/pipeline/run_pipeline.m`
- パイプラインの本体（各処理を順に呼ぶ）
- 主に次を扱う:
  - OpenAlex からの取得
  - arXiv の結果の結合（任意）
  - PDF の処理（任意）
  - 最終の table の統合
  - JSONL / CSV / XLSX / MAT の出力
  - 候補台帳への追加と更新（任意）
- 次のオプションを支える:
  - `citedByMin`, `citedByMax`
  - `seedId`, `snowballMode`
  - `useArxiv`
  - `saveRawResponses`
  - `appendToCandidates`

### `src/pipeline/run_batch_from_institutions_list.m`
- レビュー済みリストの機関ごとに `run_pipeline` を実行し、結果をまとめる
- `batch_meta.json`、`institutions_used.csv`、`batch_summary.csv`、`batch_search_results.jsonl` / `.xlsx`、`batch_comparison.xlsx` を出力する。`dryRun` に対応

### `src/pipeline/build_first_author_affiliations.m`
- 出力した論文の筆頭著者所属を数える（Summary シート用）

### `src/pipeline/load_run_conditions.m`
- 実行やバッチのフォルダに記録した条件を読み、`run_pipeline` / `run_batch_from_institutions_list` に渡せる形で返す

### `src/pipeline/export_run_code.m`
- 記録した実行やバッチをやり直すスクリプトを書き出す

### `src/pipeline/preview_search_count.m`
- 実行の出力を作らずに、OpenAlex の一致件数を返す

## ユーティリティ関数

### `src/util/resolve_project_path.m`
- 相対パスを、今いるフォルダではなくプロジェクトのルート基準で解決する

### `src/util/search_results_csv_table.m`
- `search_results.csv` の列の選択と順番

### `src/util/check_python_env.m`
- MATLAB がリポジトリの `venv/` を使っているかを知らせる

## 候補台帳の関数

### `src/util/append_to_candidates.m`
- 1 回の実行の最終結果を `result/candidates/candidates.jsonl` に追記する
- DOI があれば `doi_normalized`、無ければ `openalex_id` で重複を除く
- 人手管理の `status` と `note` を保持する
- 既存の行が再び見つかったとき `last_seen_run_id` を更新する

### `src/util/update_candidates_ledger.m`
- 指定した台帳の行の `status` と `note` を更新する
- 行の指定には、正規化した DOI、DOI の URL、`doi:...`、OpenAlex ID が使える
- 使える status:
  - `new`
  - `reviewed`
  - `rejected`
  - `registered_RPxx`

### `src/util/normalize_candidate_doi.m`
- 台帳の照合用に DOI の文字列を正規化する
- `https://doi.org/` や `doi:` を取り除き、小文字にする

## OpenAlex の関数

### `src/openalex/fetch_openalex_works.m`
- 絞り込み、並び替え、ページ送り、応答の保存を行いながら、OpenAlex の論文を取得する
- 列の型が決まった MATLAB の table と、取得の情報を返す
- 429 / 503 の応答は再試行する

### `src/openalex/get_openalex_rate_limit_status.m`
- OpenAlex `/rate-limit` を問い合わせる
- 通信するスモークテストと、再試行の判断で使う
- 続行に十分な残量があるかを返す

### `src/openalex/build_openalex_filter.m`
- OpenAlex 側で絞り込むための filter 文字列を組み立てる
- 主に次を含む:
  - 言語
  - Open Access
  - 抄録の有無
  - 撤回論文の除外
  - 機関 ID
  - 出版日、国コード、文献種別
  - `cited_by_count` の下限と上限

### `src/openalex/fetch_citing_works.m`
- 起点の論文（DOI または OpenAlex Work ID）を特定する
- 起点の論文を引用する論文を取得する

### `src/openalex/fetch_referenced_works.m`
- 起点の論文（DOI または OpenAlex Work ID）を特定する
- 起点の論文の参考文献（1-hop）を取得する

### `src/openalex/prepare_institutions_csv.m`
- reviewed-v2 形式の機関候補 CSV を作る
- `mergeWith` を指定すると、以前のレビュー結果を残して作り直す

### `src/openalex/load_institutions_list.m`
- 機関リスト CSV を検証し、機関ごとにまとめる
- CSV の行ごとではなく、対象の機関（`account`）ごとに 1 行を返す

### `src/openalex/lookup_institution_id.m`
- 機関名で OpenAlex を検索し、ID の一覧を出す

### `src/openalex/resolve_institution_ids.m` / `require_institution_ids.m`
- 機関名を ID にする。名前全体が一致するものだけを使い、一致が無いか同名が複数あれば候補を示して止まる

### `src/openalex/normalize_institution_name.m` / `match_first_author.m`
- 機関名を全体で比べ、筆頭著者の所属を判定する

### `src/openalex/check_institution_ids.m`
- リストの機関 ID を照会し、アカウントに合わない名前を報告する

### `src/openalex/promote_reviewed_institutions_csv.m`
- レビュー済みの候補 CSV をバッチの入力にコピーする（元はバックアップする）

### `src/openalex/fetch_arxiv_works.m` / `build_arxiv_query.m`
- 同じ検索構文で arXiv のプレプリントを取得する

## 変換（adapter）の関数

### `src/adapters/openalex_to_normalized_works.m`
- OpenAlex の生の行を、AnyResearch の共通の列の table に変換する
- 主に次を追加する:
  - 正規化した DOI
  - データセット、ライブラリ、コード、指標の言及
  - `repro_signal_score`

### `src/adapters/arxiv_to_normalized_works.m`
- arXiv の行を、OpenAlex と同じ列構成に変換する

### `src/adapters/detect_repro_signals.m`
- 題名と抄録を辞書の語と照合する
- 主に次を生成する:
  - `mentions_dataset`
  - `mentions_code`
  - `mentions_library`
  - `mentions_metrics`
  - `repro_signal_score`
  - `matlab_mentioned`

## 分析の関数

### `src/analytics/citation_velocity.m`
- 論文ごとの citation velocity を計算する
- `counts_by_year` の実測値があれば優先する
- 無い場合は、出版からの経過年数で近似する

### `src/analytics/topic_growth_rate.m`
- 年ごとの論文数を集計する
- 前年比の増加率を計算する

### `src/analytics/institution_dominance.m`
- 筆頭著者所属ごとの論文数と被引用数の占有率を集計する

### `src/analytics/compute_analytics.m`
- table / JSONL / CSV を受け付ける、分析の共通の入口

## 出力の関数

### `src/export/excel_write_overview.m`
- Overview シートを作る
- 筆頭著者と所属、`fwci`、`citation_percentile`、`repro_signal_score` を含む

### `src/export/excel_write_detail.m`
- Detail シートを作る
- repro signal の内訳の列と、`funders`・`awards` を含む

### `src/export/export_excel_workbook.m`
- Excel 出力の入口

### `src/export/export_candidates_xlsx.m`
- 台帳を `candidates.xlsx` に出力する
- `status`, `note`, `repro_signal_score`, `fwci` などを、絞り込みやすい順に並べる
- COM で書けない環境では予備の方法で書く

### `src/export/export_candidates_md.m`
- `status="reviewed"` の行を EasyMolKit 向け Markdown に出力する
- DOI のリンクと、`repro_signal_score` による Tier の初期値を付ける

### `src/export/excel_limit_column_widths.m`
- Excel の列幅に上限をかける（`title` 60、`abstract` 80、他は 40。折り返さない）

### `src/export/write_batch_comparison_xlsx.m`
- バッチの機関別・年別の比較ブックを出力する

## topicmap サンプルの関数

これらの関数は `examples/+topicmap/` 配下にあります。`src/` ではなく `examples/` に置かれているのは、プロダクト本体ではなく後段のサンプルだからです。

### `examples/+topicmap/setup.m`
- リポジトリルートと最新の `search_results.jsonl` を解決する
- `result/examples/topicmap/` 配下の出力先を構成する
- サンプル単体で動くための設定を集約する

### `examples/+topicmap/env_check.m`
- 必須 Toolbox と BERT / UMAP の前提条件を検出する
- pipeline を実行できるかの判定と警告を返す

### `examples/+topicmap/read_search_results.m`
- `search_results.jsonl` を読む
- topic-map pipeline 用の列構成にそろえる
- 抄録が無くても、題名だけの行を使えるようにする

### `examples/+topicmap/extract_text.m`
- 題名と抄録から pipeline の入力テキストを組み立てる
- 以前の OpenAlex `abstract_inverted_index` には依存しない

### `examples/+topicmap/clean_text.m`
- 単語分割とベクトル化の前の、軽いテキスト整形を行う

### `examples/+topicmap/build_term_matrix.m`
- クラスタの要約に使う bag-of-words 行列を作る
- `top_terms` 向けのストップワード除去と、軽い複数形正規化を行う

### `examples/+topicmap/default_stopwords.m`
- クラスタのラベル用の、英語と汎用学術語のストップワード一覧を返す

### `examples/+topicmap/compute_tfidf.m`
- クラスタのラベルの点数付けに使う TF-IDF を計算する

### `examples/+topicmap/embed_documents.m`
- topic-map pipeline 用の BERT-Base 埋め込みベクトルを作る
- サポートパッケージと GPU の有無の確認は、共通の設定で扱う

### `examples/+topicmap/reduce_layout.m`
- クラスタリング用の 5 次元と、描画用の 2 次元への次元削減を行う

### `examples/+topicmap/make_run_dir.m`
- `result/examples/topicmap/` の下だけに出力フォルダを作る

### `examples/+topicmap/summarize_clusters.m`
- クラスタごとの `top_terms` と `representative_titles` を作る
- ストップワードの除去はラベル作りだけに使い、埋め込みには影響させない

### `examples/+topicmap/plot_topic_map.m`
- 次元削減した座標とクラスタ ID から、2 次元の topic map の PNG を描く

### `examples/+topicmap/write_utf8_csv.m`
- Excel で安全に開ける UTF-8 BOM CSV を書く

## topicmap サンプルの入口

### `examples/topic_map_pipeline.m`
- topic-map の pipeline を最初から最後まで実行する
- 実行内容:
  - `search_results.jsonl` 読み込み
  - BERT-Base embedding
  - UMAP による 5 次元削減
  - 5 次元上での `kmeans` clustering
  - UMAP による 2 次元削減
  - CSV / PNG / run-meta 出力

## 実行の成果物の構成

パイプラインの内部では MATLAB の table を扱います。

1. API の応答は、列の型が決まった MATLAB の table に変換される
2. 最終の結果は `run_pipeline(...).T` として返る
3. `search_results.jsonl` は機械処理用の正本である
4. `search_results.csv` と `search_results.xlsx` は、そこから作る閲覧用の出力である
5. `search_results.mat` は MATLAB table をそのまま保持する

## スモークテスト

プロジェクトのルートで、テストを名前で実行します。

```matlab
addpath("test/smoke");
test_analytics_smoke
```

OpenAlex を呼ぶテスト（`test_snowball_smoke`、`test_run_batch_smoke` の一部など）は、API の利用枠を使います。

### `test_phase6a_params_smoke.m`
- 検索パラメータ処理
- 再試行の実装
- OR 検索の回帰
- `citedByMin` / `citedByMax`

### `test_repro_signals_smoke.m`
- 既定の repro signal の辞書
- 独自の JSON による上書き
- adapter への受け渡し

### `test_analytics_smoke.m`
- `citation_velocity`
- `topic_growth_rate`
- `institution_dominance`
- `compute_analytics`

### `test_snowball_smoke.m`
- `fetch_citing_works`
- `fetch_referenced_works`
- `run_pipeline` の seed モードの通し確認

### `test_load_institutions_list_smoke.m`
- 旧形式と reviewed-v2 形式の機関リスト CSV の読み込み
- 不正 ID 検出
- 重複の処理

### `test_run_batch_smoke.m`
- バッチの入力の読み込み
- 複数 ID のまとめ
- 連結した ID の受け渡し
- dry run の動作

### `test_candidates_ledger_smoke.m`
- 候補台帳への追加と重複の除去
- `status` / `note` の保持
- 候補の Markdown / XLSX 出力
- DOI / OpenAlex ID 正規化
- `update_candidates_ledger` の status の検証

### `test_topicmap_p0_smoke.m`
- `search_results.jsonl` の直接の読み込みと、以前の依存が無いことの確認

### `test_topicmap_p2_smoke.m`
- サンプル単体の設定、環境の検出、出力先が `result/examples/topicmap/` の下に収まることの確認

### `test_topicmap_helpers_smoke.m`
- テキスト抽出、整形、行列作成の補助関数の確認
- `top_terms` 向けのストップワード除去と、複数形正規化の確認

### `test_topicmap_p3_smoke.m`
- topic-map のスクリプトと、前提条件の確認
- クラスタ要約の CSV と topic map の PNG

### その他のテスト

- 検索条件と機関の照合: `test_search_correctness_smoke.m`、`test_institution_matching_smoke.m`、`test_first_author_affiliations_smoke.m`
- 実行の記録、読み込み、書き出し: `test_run_meta_conditions_smoke.m`、`test_batch_meta_smoke.m`、`test_load_run_conditions_smoke.m`、`test_export_run_code_smoke.m`
- 出力: `test_excel_export_smoke.m`、`test_output_readability_smoke.m`、`test_excel_config_run_info_smoke.m`
- 文書（リンク、日英の構成、版、コードの名前）: `test/unit/` の `test_doc_links.m`、`test_doc_pairs.m`、`test_doc_version.m`、`test_doc_code.m`
- パスと設定: `test_project_paths_smoke.m`、`test_config_precedence_smoke.m`、`test_run_args_over_env_smoke.m`

## 関連ドキュメント

- [クイックスタート](quickstart.ja.md)
- [Examples](examples.ja.md)
- [機関バッチの手順](workflows/benchmark_institutions.ja.md)
- [再現候補探索の手順](workflows/repro_discovery.ja.md)
- [変更履歴](CHANGELOG.ja.md)
