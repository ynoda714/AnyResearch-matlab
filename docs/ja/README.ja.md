# AnyResearch

🇬🇧 [English](../../README.md)

**MATLAB から学術文献を検索し、そのままレビューに使える Excel を作ります。**

[![Open in MATLAB Online](https://www.mathworks.com/images/responsive/global/open-in-matlab-online.svg)](https://matlab.mathworks.com/open/github/v1?repo=ynoda714/AnyResearch-matlab)

> *個人の余暇プロジェクトです。MathWorks とは無関係です。結果は利用者自身で確認してください。*

## これは何か

AnyResearch は、キーワードでの文献収集、研究動向の確認、複数機関の比較を行う MATLAB のパイプラインです。[OpenAlex](https://openalex.org/)（任意で [arXiv](https://arxiv.org/) も）から学術情報を取得し、Excel・CSV・JSONL に出力します。

大学の教員・職員・大学院生を想定しています。AnyResearch は素材を整えるところまでで、解釈は利用者が行います。

| 場面 | 知りたいこと | 使うもの |
|---|---|---|
| 研究テーマの選定 | どの話題が伸びているか | キーワード検索 + Summary シート |
| 文献レビュー | この分野のレビュー論文は何か | `filterType="review"` |
| 競合調査 | 他の機関は何を発表しているか | 機関バッチ |
| 大学の IR・企画 | ベンチマーク大学と比べてどうか | 機関バッチ + Analytics |
| 再現候補の探索 | 再現できそうなケモインフォ論文はどれか | 検索 + 候補台帳 |

4 つの層でできています。**主な用途は Layer 0 だけで足ります。**

| Layer | 追加で必要なもの | できること |
|---|---|---|
| **0（コア）** | なし | キーワード検索、Excel（4 シート）、JSONL / CSV |
| **1（バッチ）** | 機関リスト CSV | 複数機関の処理と `batch_comparison.xlsx` |
| **2（Analytics）** | なし | citation velocity、topic growth rate、institution dominance |
| **3（PDF）** | Text Analytics Toolbox または Python | OA PDF の取得、本文抽出、キーワード証拠 |

## 必要なもの

| 項目 | 使う場面 |
|---|---|
| MATLAB R2026b 以降 | すべて |
| OpenAlex の API キー（無料アカウント） | すべて |
| Text Analytics Toolbox | PDF の本文抽出（任意） |
| Python とリポジトリ内の `venv/` | PDF の予備エンジン（任意。[クイックスタート](quickstart.ja.md)を参照） |

それより古い版は確認していません。Excel の書式（スタイル、列幅）には Windows と Excel が必要です。無い環境では、書式なしでデータを書き込みます。

## はじめ方

### MATLAB Online

1. 上の **Open in MATLAB Online** をクリックします。このリポジトリのコピーが開きます。
2. API キーを設定してから、下のアプリかスクリプトを実行します。Online では **Open output folder** はフォルダを開かず、場所を表示します。

### デスクトップ

1. クローンします: `git clone https://github.com/ynoda714/AnyResearch-matlab.git`
2. MATLAB で、リポジトリのルートを現在のフォルダにします。
3. API キーを設定してから、下のアプリかスクリプトを実行します。

### API キー

[openalex.org](https://openalex.org/) で無料アカウントを作り、[openalex.org/settings/api](https://openalex.org/settings/api) からキーを控えます。アプリの **Settings** タブに入力するか、`config/settings.example.json` を元に `config/settings.json` を作ります。

```json
{
  "openalex": {
    "api_key": "YOUR_API_KEY_HERE"
  }
}
```

### アプリ

```matlab
addpath("mlapp")
AnyResearchApp
```

リポジトリのルートで実行します。アプリでは、過去の実行の条件を読み込む（**Load past conditions...**）ことと、直前の実行をやり直すスクリプトを書き出す（**Export code**）こともできます。詳しくは [GUI の使い方](quickstart.ja.md#任意-guianyresearchappmlapp) を参照してください。

### コード

`main_run_pipeline.m` の Section 0 を編集します。

```matlab
query      = "renewable energy forecasting";
fromDate   = "2023-01-01";
toDate     = "2025-12-31";
sortBy     = "cited_by_count:desc";
filterType = "";
```

Section 0、続けて Section 1 を **セクションの実行**（`Ctrl+Enter`）で実行します。

Section 0 のその他の値は、最初は `language = "en"`、`requireOpenAccess = true`、`requireAbstract = true`、`filterCountryCode = "JP"`（日本の機関の著者がいる論文）です。必要に応じて変えてください。

検索の書き方:
- AND: 空白で区切る
- OR: `|`
- フレーズ: 引用符で囲む
- まとまり: `( )`。AND と OR を混ぜるときは括弧を使う（例: `MATLAB (Simulink | Octave)`）

国の指定（`JP|US`、`JP+US`）、題名と抄録だけを検索する方法、機関名の照合の規則は [クイックスタート](quickstart.ja.md) を参照してください。

## 出力

```text
result/runs/<YYYYMMDD_HHMMSS>/
  search_results.xlsx
  search_results.jsonl
  search_results.csv
  logs/run_meta.json
```

| シート | 内容 |
|---|---|
| **Overview** | 題名、DOI、出版年、筆頭著者と所属、被引用の指標、OA の有無、掲載誌、文献種別、抄録 |
| **Detail** | 著者、所属、研究費（funders・awards）、PDF の状態、話題などの詳細 |
| **Summary** | 年別の件数、平均被引用数、citation velocity、増加率。機関の条件があるときは、結果の筆頭著者所属の内訳 |
| **Config** | 検索条件と実行の記録 |

**件数について**
- 筆頭著者の所属の条件は、取得した後に判定します。そのため確認できるのは取得した分（最大 Max records 件）だけです。検索前に示す件数は、この判定の前の件数です。
- Search タブの **Max records** の既定は **1,000 件**です。先にヒット件数を確認し、上限を超えるときだけ、先頭の N 件・全件・中止を選びます。スクリプトでは `run_pipeline` に `maxRecords` を渡します。
- OpenAlex は索引を常に更新しています。1 回の検索でページを順に取得する間に総数が少し変わることがあり、保存される行数が最初のヒット数と数 % ずれる場合があります。保存される行は OpenAlex が返した内容そのままで、後で同じ検索をすると少し違う集合になることがあります。

## 機能

### 機関バッチ（Layer 1）

複数の大学・機関をまとめて処理し、比較します。

**手順 1: 機関リストを作る**

```matlab
addpath("src/openalex")
prepare_institutions_csv(["Example Research University", "Example Technical University", "Example Metropolitan University"], ...
    countryFilter="JP", maxCandidates=3)
% -> data/list/institutions_candidate.csv に候補を出力
% -> include / role / note を確認し、機関リスト CSV として保存

lookup_institution_id("Example Research University")
```

`institutions_candidate.csv` はバッチで使う形式なので、列名の変更は不要です。`include=1` になるのは、入力した名前と全体が一致する機関だけです。附属病院、別名、似た名前の機関は `include=0` で並ぶので、使うかどうかを決めてください。

アプリの Batch タブでは、Step 1 で土台のリストを選ぶ（**Load institutions CSV...**）か、リストなしで始めます（**Start new list**）。**Run with this list** は、選んだリストのまま実行の段へ進みます。Step 2 の表で色の付いた行は入力した機関ではなく（理由は `match` 列）、灰色の行は、今回の検索に出なかったために現在のリストから引き継いだものです。**Include all** は入力した機関名と名前が一致する行を選び、**Include none** は選択を外します。Promote では日付入りの保存先を選び、保存したリストがバッチの入力になります。既存の保存先には確認を表示し、元のファイルは `.bak` として残します。

**手順 2: バッチを実行する**

`main_run_batch.m` で:
- `prepareList=true`: Section 0.5 で候補 CSV を作り直す
- `dryRun=true`: 条件と件数だけを確認する
- 通常の実行: `result/batch/<YYYYMMDD_HHMMSS>/` に出力する

詳しくは [機関バッチ運用](workflows/benchmark_institutions.ja.md) を参照してください。

### Analytics（Layer 2）

Summary シートと `batch_comparison.xlsx` に自動で追加されます。

| 指標 | 意味 |
|---|---|
| `avg_citation_velocity` | 1 件あたりの年間被引用の平均 |
| `growth_rate_pct` | 論文数の前年比の増加率 |
| `institution_dominance` | 論文数と被引用数の占有率をもとにした合成指標 |

### PDF 拡張（Layer 3）

| 機能 | 引数 | 内容 |
|---|---|---|
| PDF の取得と抽出 | `enablePdfDownload` | OA の PDF を取得し、本文を抽出する |
| キーワード証拠 | `enableKeywordEvidence` | 本文からキーワードの該当箇所を取り出す |

エンジン 1 は `extractFileText()`（Text Analytics Toolbox）、エンジン 2 は予備の Python pdfminer です。アプリの PDF の設定は Search にだけ効きます。

### arXiv のプレプリント

`useArxiv = true` で arXiv の結果を追加します（`source_dataset = "arxiv"`）。DOI の重複は除きます。既定は切です。機関・国・文献種別・引用数の条件や Seed を指定したときは追加しません。arXiv の情報では、その条件を確かめられないためです。

### 候補台帳

表計算ファイルを写し替えずに、複数回の実行から候補を集めます。

- `appendToCandidates=true`: 結果を `result/candidates/candidates.jsonl` に追加する
- `candidates.xlsx`: 選別用の一覧
- `update_candidates_ledger(...)`: 行に `reviewed` / `rejected` / `registered_RPxx` を付ける
- `repro_candidates.md`: `reviewed` の行だけを書き出す

詳しくは [再現候補の探索](workflows/repro_discovery.ja.md) を参照してください。`search_results.jsonl` を入力にする応用例は [Examples](examples.ja.md) にあります（本体の機能ではありません）。

## ディレクトリ構成

```text
main_run_pipeline.m     単一検索（セクションごとに実行）
main_run_batch.m        機関バッチ
mlapp/                  GUI（AnyResearchApp.mlapp）
src/                    パイプライン、OpenAlex の取得、出力、分析、PDF、アプリ
config/                 設定の例
data/list/              機関リスト（Git では追跡しない）
examples/               応用例
test/                   スモークテスト
docs/                   文書（日本語は docs/ja/）
result/                 実行の出力（Git では追跡しない）
```

## 制限、データ、ライセンス

**制限**

- 筆頭著者の所属の条件は、取得した分だけを確認します。
- arXiv の情報で確かめられない条件を指定したときは、arXiv の結果を追加しません。
- Excel の書式には Windows と Excel が必要です。

**データ。** 学術情報は OpenAlex と arXiv から取得します。検索条件はこれらのサービスに送られます。API キーを送る先は OpenAlex だけです。

**ライセンス。** [MIT License](../../LICENSE)。利用するサービスとライブラリは [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md) に記載しています。

**貢献。** 不具合の報告と要望は Issue で受け付けます。[CONTRIBUTING.md](../../CONTRIBUTING.md) を参照してください。

## 文書の一覧

| やりたいこと | 日本語 | English |
|---|---|---|
| 手順と FAQ を知る | [クイックスタート](quickstart.ja.md) | [Quick start](../quickstart.md) |
| 機関を比較する | [機関バッチ運用](workflows/benchmark_institutions.ja.md) | [Benchmark institutions](../workflows/benchmark_institutions.md) |
| 再現候補を探す | [再現候補の探索](workflows/repro_discovery.ja.md) | [Repro discovery](../workflows/repro_discovery.md) |
| 関数とテストを調べる | [リファレンス](reference.ja.md) | [Reference](../reference.md) |
| 応用例を試す | [Examples](examples.ja.md) | [Examples](../examples.md) |
| 変更点を知る | [変更履歴](CHANGELOG.ja.md) | [Changelog](../../CHANGELOG.md) |
