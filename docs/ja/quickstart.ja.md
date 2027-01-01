# クイックスタート — AnyResearch

&nbsp; [English](../quickstart.md)

> 最終更新: 2027-01-01

---

## 前提

`search_results.jsonl` を使う任意の standalone example は [examples.ja.md](examples.ja.md) にまとめています。これらはコア製品パイプラインのサポート対象外です。

主な用途は Layer 0（Core）だけで足ります。Layer 1・2・3 は必要なときだけ追加します。

| 項目 | Layer | 必須/任意 | 備考 |
|---|---|---|---|
| MATLAB R2026b 以降 | 0 | 必須 | コアパイプラインと `AnyResearchApp.mlapp` の実行に必要 |
| OpenAlex API Key | 0 | 必須 | 無料。[openalex.org/settings/api](https://openalex.org/settings/api) で取得 |
| 機関リスト CSV | 1 | 任意 | バッチ実行に使う機関 ID の CSV |
| Text Analytics Toolbox | 3 | 任意 | PDF の本文抽出に使用 |
| Python + `venv/`（3.12 で確認） | 3 | 任意 | PDF の予備エンジンのみ |

---

## セットアップ

### 1. API Key を設定する

```
Copy config/settings.example.json → config/settings.json
```

```json
{
  "openalex": {
    "api_key": "YOUR_OPENALEX_API_KEY"
  }
}
```

環境変数でも指定できます。
```
ANYRESEARCH_OPENALEX_API_KEY=YOUR_KEY
```

環境変数は `config/settings.json` より優先されます。検索の条件はスクリプトやアプリの指定が使われ、設定ファイルや `ANYRESEARCH_OPENALEX_*` の検索用の環境変数は使いません。

### 2. Python 環境（Layer 3: PDF の処理だけに使う）

```powershell
python -m venv venv
venv\Scripts\activate
pip install -r src/python/requirements.txt
```

環境は `python -m venv venv` で作成してください（`uv venv` で作った環境は MATLAB が認識しません）。
MATLAB で Python を使い始める前に、プロジェクトのルートで
`pyenv(Version="venv\Scripts\python.exe")` を実行して選びます。MATLAB が別の Python を使っている場合は、アプリとログで知らせます。

**MATLAB Online:** 予備エンジンの Python ライブラリは入っていないため、PDF の本文抽出は `extractFileText`（Text Analytics Toolbox）だけを前提にしてください。

## 基本の使い方: キーワード検索（Layer 0 のみ）

### Step 1. `main_run_pipeline.m` の Section 0 を編集する

```matlab
query    = "renewable energy forecasting";   % 検索語
fromDate = "2023-01-01";                     % 開始日
toDate   = "2025-12-31";                     % 終了日
sortBy   = "cited_by_count:desc";             % 並び順
filterType = "";                              % 文献の種別

% Layer 3 options (default: false — Layer 0/1/2 do not require PDF)
enablePdfDownload   = false;    % Layer 3: PDF のダウンロード
```

**検索の構文:**
| 操作 | 書き方 | 例 |
|---|---|---|
| AND | スペースで区切る | `"renewable energy forecasting"` |
| OR | `|` を使う | `"solar|wind energy"` |
| フレーズ | 引用符で囲む | `'"deep learning"'` |
| グループ化 | 括弧を使う | `"MATLAB (Simulink\|Octave)"` |

AND と OR は括弧なしで混ぜられません。`"a b|c"` は受け付けないので、`"a (b|c)"`（または `"(a b)|c"`）と書いてください。大文字の `AND` / `OR` は同じ意味の演算子として使えます。小文字の `and` / `or` は通常の検索語です。

**筆頭著者の機関（`firstAuthorInstitution` / `firstAuthorInstitutionId`）:** [機関名の照合の規則](#機関名の照合の規則) を参照してください。

**国フィルタ（`filterCountryCode`）:** 2 文字の国コードで、**どの**著者の所属機関にも一致します（筆頭著者に限りません）。
| 操作 | 書き方 | 例 |
|---|---|---|
| 1 か国 | コード | `"JP"` |
| OR | `\|` を使う（`,` と `;` も可） | `"JP\|US"` |
| AND（国際共著） | `+` を使う | `"JP+US"` |

コードは自動で大文字になります。`|` と `+` は混ぜないでください。コードをスペースで区切ることもできません。

**検索の対象（`searchField`、GUI は *Search in*）:** `"all"`（既定）はタイトル・abstract・全文を対象にするため、結果にはタイトルや abstract に検索語が見えない行も含まれます。`"title_and_abstract"` はタイトルと abstract だけを対象にします。`run_pipeline(..., searchField="title_and_abstract")` で指定します。GUI では *Search in* で同じ選択ができます。

ダウンロードした PDF のキーワード証跡（Layer 3）にも同じ構文を使います。PDF の本文のどこかに AND の語がすべて現れれば、クエリを満たします。

**`sortBy` の選択肢:**
| 値 | 説明 |
|---|---|
| `"cited_by_count:desc"` | 被引用数の多い順（影響の大きい論文を優先） |
| `"publication_date:desc"` | 新しい順（最新の動向を追う） |
| `"relevance_score"` | 関連度順（OpenAlex の既定） |

**`filterType` の選択肢:**
| 値 | 対象 |
|---|---|
| `""` | すべての種別（既定） |
| `"article"` | 原著論文のみ |
| `"review"` | レビュー論文のみ（文献レビューに向く） |
| `"article,review"` | 原著論文とレビュー |

撤回された論文は既定で除外されます（`is_retracted:false`）。

### 機関名の照合の規則

- **ID が優先。** 機関 ID を指定した場合、名前や別名で他の機関を足しません。
- **名前は全体一致。** 大文字小文字、記号、余分な空白、先頭の "The" は無視し、`&` は `and` とみなします。他の機関名の一部に当たるだけでは一致しません。
- **関連する組織は自動では足しません**（大学病院、研究所、旧名、略称）。必要なら ID を追加してください。
- **一致する機関が無いと検索は止まり**、ID 付きの候補を表示します。OpenAlex は現在の正式名を使います。たとえば `Osaka University` は `The University of Osaka` で登録されています。アプリでは候補の一覧から選べます。
- **同じ名前の機関が複数ある**場合は ID を指定します。2 文字の国コード 1 つの指定で 1 つに絞れる場合も実行できます。
- **筆頭著者の所属は取得後に判定します。** OpenAlex の条件はどの著者の所属にも一致するため、AnyResearch が筆頭著者を確認します。対象は取得した分（最大 `maxRecords`、既定 1,000 件）だけで、超えた分は確認せず、件数をログに示します。

Summary シートには、結果の筆頭著者所属と、条件に一致したかどうかの内訳が出るので、何を数えたかを確認できます。

### Step 2. Section を実行する

**Run Section**（Ctrl+Enter）で、2 つの Section を順に実行します。

| Section | 内容 | いつ実行するか |
|---|---|---|
| **0** | パラメータを設定する | 必須（検索語、期間、オプションを入力） |
| **1** | パイプラインを実行する | 必須（API 取得 → 変換 → Excel 出力） |

Section 0 は `language = "en"`、`requireOpenAccess = true`、`requireAbstract = true`、`filterCountryCode = "JP"` も指定しているため、最初は日本に限った検索になります。全ての国を対象にするには `filterCountryCode = ""` にします。

Section 1 は `run_pipeline(...)` を呼び、Layer 0–2 の処理をすべて自動で行います。

### Step 3. 出力を確認する

```
result/runs/<YYYYMMDD_HHMMSS>/
  ├─ search_results.xlsx    ← 主な出力（4 シートの Excel ブック）
  ├─ search_results.jsonl   ← 全データ（機械処理用の正本）
  ├─ search_results.csv     ← CSV 互換の出力
  └─ logs/run_meta.json     ← 条件、実際に使った値、件数
```

`search_results.csv` は、短い識別情報の列を先頭に、長い文章の列を末尾に並べます。研究費は `funders` と `awards` の列です（JSONL・CSV・Detail シート。arXiv の行は空）。CSV には重複する列を出しません。`first_author_name`、`first_author_institutions`、`last_author_institutions` を使ってください。

---

## 任意: GUI（`AnyResearchApp.mlapp`）

`AnyResearchApp.mlapp` は、`.m` ファイルを編集せずに使いたい方のための代替入口です。スクリプトの入口である `main_run_pipeline.m` と `main_run_batch.m` も、これまでどおり利用できます。

GUI を使うには、[前提](#前提)にあるとおり MATLAB R2026b 以降が必要です。

### アプリを起動する

リポジトリのルートで、MATLAB から次を実行します。

```matlab
addpath("mlapp")
AnyResearchApp
```

### タブ

| タブ | 目的 |
|---|---|
| **Search** | 日付、並び順、フィルタを指定して Layer 0 のキーワード検索を実行する。 |
| **Batch** | Layer 1 の 4 段階（開始リストを選んで機関候補を生成、レビュー、レビュー済みリストへの昇格、バッチ実行）を進める。 |
| **Analytics & PDF** | Layer 2 の citation velocity、topic growth rate、institution dominance は検索・バッチの結果に自動で含まれる。Layer 3 の PDF ダウンロード、本文抽出、キーワード証跡を設定する。 |
| **Settings** | OpenAlex API Key を入力し、`config/settings.json` に保存する。 |

Search タブの **Also search arXiv (preprints)** は既定で切です。入力した機関名に一致する機関が無い（または複数ある）ときは候補の一覧が開くので、検索する機関を選びます。

### 過去の条件の読み込みと、コードの書き出し

- **Load past conditions...**（Search タブと Batch の Step 1）は、実行の `logs/run_meta.json` かバッチの `batch_meta.json` を読み、画面に入れます。画面に欄が無い記録は引き継いで表示し、**Clear carried settings** で外せます。出力の設定は復元しません。v2.0.0 より前の実行には条件の記録が無く、読み込めません。
- **Export code**（**Open output folder** の隣）は、直前に成功した検索かバッチをやり直すスクリプトを、その出力フォルダに書き出します。

同じことはコードでもできます。

```matlab
addpath("src/pipeline")
c = load_run_conditions("result/runs/<timestamp>");
result = run_pipeline(c.query, c.fromDate, c.toDate, c.args{:});
% バッチの記録の場合:
% result = run_batch_from_institutions_list(c.institutionsCsv, c.query, c.fromDate, c.toDate, c.args{:});

scriptPath = export_run_code("result/runs/<timestamp>");
```

やり直すのは条件です。OpenAlex は常に更新されるため、結果が同じになるとは限りません。

Search タブは `main_run_pipeline.m` と同じ `result/runs/<timestamp>/` に、Batch タブは `main_run_batch.m` と同じ `result/batch/<timestamp>/` に出力します。出力の内容は [Step 3. 出力を確認する](#step-3-出力を確認する) と、バッチの [Step 3. 出力を確認する](#step-3-出力を確認する-1) を参照してください。

Batch の Step 1 では、**Load institutions CSV...** で候補の生成時に合流するリストを選ぶか、**Start new list** でリストなしから開始します。アプリには選択中のフルパスを表示します。**Run with this list** は候補の生成を飛ばして Step 4 へ進みます。Step 4 には使う機関とリストが表示され、国コード（既定は空）、言語、Open Access、並び順の欄があります。Step 3 の Promote ではレビュー済みリストの保存先を尋ね、日付入りの名前を提案します。保存したファイルが Step 4 の入力になります。既存ファイルに保存するときは確認を表示し、以前の内容を `.bak` として退避します。起動時は、存在していて別のリストを選ばなければ `data/list/institutions.csv` が既定の開始リストです。

### API Key の取り扱い

Settings タブの入力欄は標準のテキスト入力欄のため、入力中の API Key が画面にそのまま表示されます。画面共有、録画、スクリーンショットにキーが映らないようにしてください。
保存すると入力欄は空になり、タブにはキーが設定されているかどうかを表示します（値は表示しません）。キーは `config/settings.json` に平文で保存されます。このファイルは Git の追跡対象外です。コミットしないでください。
アプリ上でキーを表示したくない場合は、代わりに `ANYRESEARCH_OPENALEX_API_KEY` を設定してください。環境変数は `config/settings.json` より優先されます。

---

## 応用: 複数機関のバッチ実行

スクリプトで実行する場合は、`data/list/institutions.csv` に機関リストを用意します。
参照: [機関バッチの手順](workflows/benchmark_institutions.ja.md)

### `institutions.csv` の形式

バッチの読み込みは、次の 2 つの形式を受け付けます。

1. 旧 2 列形式

```csv
Account,openalex_institution_id
Example Research University,I1234567890
Example Medical University,I100000001
Example Medical University,I100000002
```

2. reviewed v2 形式（推奨）

```csv
account,openalex_institution_id,display_name,include,role,note
Example Medical University,I100000001,Example Medical University,1,main,
Example Medical University,I100000002,Example Medical University Hospital,1,hospital,
Example Medical University,I9999999999,Old Candidate,0,other,excluded after review
```

ルール:
- 同じ `account` の複数行は 1 つの対象機関として扱う
- `include=1` の行だけ実行する
- `include=0` の行は監査用に CSV に残してよい
- 複数 ID の対象では、バッチの出力の `openalex_institution_id` が `I1|I2|...` になる

### Step 1. `main_run_batch.m` の Section 0 を編集する

```matlab
query             = "renewable energy forecasting";
fromDate          = "2023-01-01";
toDate            = "2025-12-31";
institutionsCsv   = "data/list/institutions.csv";
maxRecords        = 1000;    % 1 機関あたり
```

`main_run_batch.m` は `filterCountryCode = "JP"` です。国の条件を外すには `""` にします。Dry run（`dryRun = true`）の件数は OpenAlex の一致件数で、筆頭著者を判定する**前**の値です。

実行の前に、`run_batch_from_institutions_list` は `load_institutions_list.m` を呼んで次を確かめます。

- 必須の列（`Account/account`、`openalex_institution_id`）
- OpenAlex の機関 ID の形式（`I` + 数字）
- `include=1` の行が 1 つも無いアカウントは警告して飛ばす
- 同じ ID が複数のアカウントに割り当てられていれば警告する

含める ID はそれぞれ照会し、名前がアカウントに合わないものは警告します（CSV は書き換えません）。対象の行が無いアカウントは検索せず、その名前を知らせます。

### Step 2. Section 0（パラメータ）→ Section 1（実行）の順に実行する

### Step 3. 出力を確認する

```
result/batch/<YYYYMMDD_HHMMSS>/
  ├─ runs/<YYYYMMDD_HHMMSS>/       ← 機関ごとの実行フォルダ
  ├─ batch_meta.json               ← バッチの条件・状態・結果
  ├─ institutions_used.csv          ← 使用した機関リストのコピー
  ├─ batch_summary.csv              ← 全機関のまとめ（状態、行数）
  ├─ batch_search_results.jsonl     ← 全機関をまとめたデータ
  ├─ batch_search_results.xlsx      ← 全機関をまとめた Excel（4 シート）
  └─ batch_comparison.xlsx          ← 機関を比較するシート
```

---

## オプション: arXiv 統合（useArxiv=true）

OpenAlex に加えて arXiv のプレプリントも取得できます。OpenAlex に未収載の論文を見たいときに役立ちます。使うには、`main_run_pipeline.m` の Section 0 で次のように指定します。

```matlab
useArxiv = true;   % OpenAlex に加えて arXiv のプレプリントも取得する（既定: false）
```

**しくみ:**
- OpenAlex の後に arXiv の API を呼び、結果を追加します。
- DOI が一致する論文は重複を除きます（OpenAlex の収載分を優先）。
- arXiv 由来の論文は `source_dataset` 列で区別できます。

**`source_dataset` で絞り込む:**

| source_dataset | 意味 |
|---|---|
| `"openalex"` | OpenAlex の収載分（学術誌、国際会議の論文など） |
| `"arxiv"` | arXiv のプレプリント |

> **注:** 機関・国・文献種別・引用数の条件や、起点の論文（seed）があるときは、arXiv の情報で確かめられないため、arXiv の結果を追加しません。理由はログと `run_meta.json` に残ります。言語と Open Access の条件は arXiv には効きません。`main_run_pipeline.m` は `filterCountryCode = "JP"` なので、arXiv を使うときは `""` にしてください。

---

## テスト

バッチの入力の流れは、次で確認できます。

```matlab
addpath("test/smoke");
test_load_institutions_list_smoke
test_run_batch_smoke          % 一部は OpenAlex を呼び、利用枠を使う
```

関連するテスト:
- `test_load_institutions_list_smoke()` は `load_institutions_list.m` を単体で確認します: 旧 2 列の CSV、reviewed v2、`include`、重複した ID、不正な ID
- `test_run_batch_smoke()` はバッチの入口を確認します: `load_institutions_list` による読み込み、`resolveInstitutionIds=false`、複数 ID の対象の `|` 区切り

`test_load_institutions_list_smoke()` は通信しません。`test_run_batch_smoke()` の通信が必要なのは後半の一部だけです。

## EasyMolKit 向け候補探索

ケモインフォマティクスの再現候補を探すときは、次の形を使います。

```matlab
query             = "Morgan fingerprint ECFP cheminformatics QSAR";
fromDate          = "2018-01-01";
toDate            = "2025-12-31";
sortBy            = "cited_by_count:desc";
filterType        = "article";
requireOpenAccess = true;
citedByMin        = 20;
filterCountryCode = "";
seedId            = "";
```

結果の絞り込み方:

- `Overview` で、`repro_signal_score`、`fwci`、`cited_by_count` の順にそれぞれ降順で並べ替えます。
- `fwci` と `citation_percentile` を使うと、古い定番だけでなく、分野と経過年数に対して強い新しい論文も見つかります。
- `repro_signal_score` は、再現しやすさの一次判定の目安です。
- `Detail` の `mentions_dataset`、`mentions_code`、`mentions_library`、`mentions_metrics` で、スコアが高い理由を確認します。

既知の論文 1 本から 1-hop の引用探索もできます。

```matlab
query         = "";
seedId        = "10.1021/ci034243x";
snowballMode  = "citing";      % または "referenced"
sortBy        = "cited_by_count:desc";
citedByMin    = 5;
```

キーワード検索と同じ `search_results.xlsx / .jsonl / .csv` 一式を生成します。

### 候補台帳

実行をまたいで候補を蓄積する場合:

```matlab
appendToCandidates = true;
```

次が更新されます:

```text
result/candidates/candidates.jsonl
result/candidates/candidates.xlsx
result/candidates/repro_candidates.md
```

確認済みの印をコードで付ける場合:

```matlab
addpath("src/util")
update_candidates_ledger( ...
    ledgerPath="result/candidates/candidates.jsonl", ...
    doiNormalized="10.1000/example", ...
    status="reviewed", ...
    note="Tier A candidate");
```

## Excel の読み方

### Overview シート
全件の一覧です。DOI を選ぶと論文のページが開きます。

### Detail シート
著者、所属、研究費、PDF の状態、抄録などの全情報です。文献レビューでは絞り込みと並べ替えを使います。

### Summary シート
年別の件数、平均被引用数、citation velocity（論文 1 本あたりの年間平均被引用数）、増加率（前年比 %）です。研究動向の分析や、研究費の申請の根拠に使えます。

### Config シート
再現できるように、検索条件と実行の記録を残します。

---

## 用途別の使い方

### (a) 文献レビュー（教員・大学院生）

学位論文の先行研究の調査や、研究費の申請の根拠集めに使います。

1. レビュー論文を集める: `filterType = "review"`
2. 被引用数の多い論文を優先する: `sortBy = "cited_by_count:desc"`
3. Overview シートでタイトルと被引用数を確認し、DOI のリンクを開く
4. Summary シートで年ごとの傾向を確認する

### (b) 機関の比較（IR・図書館）

自機関の研究成果を、他の機関と比較します。

1. `data/list/institutions.csv` に機関リストを用意する
2. `main_run_batch.m` で `filterCountryCode = "JP"` を指定する
3. 機関ごとの Excel と `batch_summary.csv` で、論文数と被引用数を比較する

### (c) 技術動向の分析（企業の技術者・知財部門）

手元の MATLAB 環境で、有料のデータベースを追加せずに技術動向と先行技術を調べます。

1. 技術の語で検索する（例: `query = "LiDAR autonomous driving"`）
2. `sortBy = "publication_date:desc"` で最新の成果を上に出す
3. Detail シートの著者と所属の列で、主なプレイヤーを把握する
4. Summary シートの年ごとの件数から、技術の成熟度を見る

### (d) ケモインフォマティクスの再現論文探し（EasyMolKit 連携）

EasyMolKit で再現実験の対象になりそうな、公開済みのケモインフォマティクス論文を探します。

**研究対象ごとのクエリの例:**

| 研究対象 | クエリの例 |
|---|---|
| 水溶解度（ESOL） | `"ESOL aqueous solubility prediction"` |
| 血液脳関門（BBBP） | `"BBBP blood brain barrier permeability"` |
| 分子フィンガープリント | `"Morgan fingerprint ECFP cheminformatics QSAR"` |
| グラフニューラルネットワーク | `"graph neural network molecular property prediction"` |
| 分子の言語モデル | `"SMILES transformer cheminformatics"` |
| 説明可能性 | `"SHAP feature importance molecular descriptor"` |

**推奨の設定:**

```matlab
query      = "Morgan fingerprint ECFP cheminformatics QSAR";
fromDate   = "2018-01-01";
toDate     = "2025-12-31";
sortBy     = "cited_by_count:desc";   % 影響が大きく、よく検証された論文を優先
filterType = "article";               % 原著論文のみ
requireOpenAccess = true;             % PDF を入手できる論文のみ
filterCountryCode = "";               % 国で絞らない（ケモインフォマティクスは国際的な分野）
```

**再現しやすさを読み取る列:**

| 列 | 見る点 |
|---|---|
| `is_oa` | `true` なら PDF を入手できる。再現の前提 |
| `cited_by_count` | 多いほど検証されている。正しい値を確かめやすい |
| `abstract` | 公開データセット（ESOL、BBBP、MoleculeNet、FreeSolv）や GitHub のリンク |
| `source_name` | 主な掲載誌: J. Chem. Inf. Model., J. Cheminform., ACS J. Chem. Theory Comput. |

AnyResearch の検索結果から EasyMolKit の RP 登録までの全体の流れは、[再現候補探索の手順](workflows/repro_discovery.ja.md)を参照してください。

---

## FAQ

**Q. OpenAI の API Key は必要ですか？**  
A. 不要です。AnyResearch は OpenAI を使いません。Layer 2 の分析（citation velocity、topic growth rate、institution dominance）は、外部の AI サービスなしで動きます。

**Q. API Key なしでも動きますか？**  
A. 2026 年 2 月から、OpenAlex は API Key を必須にしています。Key は無料で取得できます。

**Q. 無料枠はどのくらいですか？**  
A. 無料枠は 1 日あたり約 $1 分の利用で、List+Filter が約 10,000 回、Search が約 1,000 回、PDF が約 100 回です。

**Q. 検索結果が Max records を超えたらどうなりますか？**
A. Run Search は最初にヒット件数を確認します。Max records（既定 1,000 件）を超える場合は、「先頭 N 件」「その回だけ全件」「キャンセル」を選べます。全件を選んでも欄の値は変わりません。OpenAlex の索引は継続的に更新されるため、保存される行数が最初の件数と少し異なる場合があります。

**Q. GUI で出力フォルダを開くには？**
A. Search または Batch が成功した後、ウィンドウ下部の **Open output folder** を選びます。

**Q. Batch タブで長い機関候補の一覧をレビューするには？**
A. Step 2 では、入力した機関でない行に色が付き（理由は `match` 列）、今回の検索で返らず現在のリストから引き継がれた行は灰色で表示されます。**Include all** は名前がアカウントと一致する行だけを含めます。病院などは 1 行ずつ選びます。**Include none** は全行を外します。その後、レビューを保存します。

**Q. 機関の条件は必須ですか？**  
A. いいえ。`query=` のキーワードだけで使えます。機関の絞り込みは任意です。

**Q. PDF の処理が遅い、または不要です。**  
A. `enablePdfDownload=false` にすると、PDF の処理を完全に飛ばします。

---

## トラブルシューティング

### API キー

**`run_pipeline:NoApiKey` エラー**  
`config/settings.json` に `openalex.api_key` が設定されていません。
1. `config/settings.example.json` を `config/settings.json` にコピーする
2. `api_key` を記入する（[openalex.org/settings/api](https://openalex.org/settings/api) で無料取得）
3. または環境変数 `ANYRESEARCH_OPENALEX_API_KEY=YOUR_KEY` を設定する

**キーを設定したのに 401 / 403 エラーになる**
- キーを正しくコピーしたか確認する（前後の空白に注意）
- OpenAlex のアカウントのページで、キーが有効かを確認する

---

### 結果が 0 件

**`rows_fetched=0` — 出力ファイルは作られるが、行が無い**  
次の順に確認してください。
1. 機関の条件があるときは、エラーの候補一覧か Summary シートと、取得の上限に達していないかを確認する
2. `query` の綴りを確認する（例: `"machine leraning"` → `"machine learning"`）
3. `fromDate` / `toDate` が狭すぎないか確認する（期間を広げてみる）
4. Open Access のみに絞っている場合は `requireOpenAccess=false` を試す
5. `requireAbstract=false` を試す（抄録の無い新しい論文が入る）
6. `filterCountryCode` を指定している場合は、一度 `""` にする。`"JP+US"`（AND）は両国の著者がいる論文だけになる

---

### 通信とタイムアウト

**`webread` のエラー・タイムアウト**
- VPN や組織のファイアウォールが外部 API の呼び出しを遮断している可能性がある
- 時間をおいて検索し直す。回数制限の応答（429 / 503）は自動で再試行する

---

### Excel の出力

**Excel で開いていると保存エラーになる**  
対象の `search_results.xlsx` を閉じてから実行し直してください。

**Windows でない、または Excel が無い環境**  
COM モードは使えませんが、パイプラインは自動で予備のモード（`writecell`）に切り替えます。日本語は保たれます。見出しの書式、列幅、列幅の上限は、予備のモードでは適用されません。

---

## 関連ドキュメント

| ファイル | 内容 |
|---|---|
| [README.ja.md](README.ja.md) | 機能の概要、クイックスタート、構成 |
| [workflows/repro_discovery.ja.md](workflows/repro_discovery.ja.md) | EasyMolKit 向けの候補台帳の手順 |
| [CHANGELOG.ja.md](CHANGELOG.ja.md) | 主な変更履歴 |
| [reference.ja.md](reference.ja.md) | 関数と smoke test のリファレンス |
| [THIRD_PARTY_NOTICES.md](../../THIRD_PARTY_NOTICES.md) | データの出典とライブラリの表示 |
| [CONTRIBUTING.md](../../CONTRIBUTING.md) | 不具合の報告、機能の要望、プルリクエスト |
| [LICENSE](../../LICENSE) | MIT License |
