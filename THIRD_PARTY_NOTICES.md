# Third-Party Notices - AnyResearch

This document lists third-party data sources, APIs, software libraries, and optional add-ons used by AnyResearch or its standalone examples.

## Data Sources

### OpenAlex

- Provider: OurResearch
- Website: https://openalex.org/
- License: [CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/)
- Usage: AnyResearch queries the OpenAlex REST API to retrieve scholarly metadata.
- Attribution note: OpenAlex data is released under CC0 and does not require attribution, though upstream publisher and repository metadata may have their own provenance.
- API documentation: https://docs.openalex.org/

### arXiv

- Provider: arXiv (Cornell University)
- Website: https://arxiv.org/
- Terms: [arXiv API Terms of Use](https://info.arxiv.org/help/api/tou.html)
- Usage: Optional preprint metadata (`useArxiv`, off by default)

## Python Libraries (Layer 3 only)

The following libraries are used only in the optional PDF extraction engine under `src/python/`.

### pdfminer.six

- License: MIT License
- Repository: https://github.com/pdfminer/pdfminer.six
- Usage: PDF text extraction fallback engine

### pdfplumber

- License: MIT License
- Repository: https://github.com/jsvine/pdfplumber
- Usage: PDF text extraction, tried when pdfminer.six returns no text

### PyPDF2 / pypdf

- License: BSD 3-Clause License
- Repository: https://github.com/py-pdf/pypdf
- Usage: PDF text extraction, tried after pdfplumber

### pypdfium2

- License: Apache License 2.0 for the binding; PDFium is under BSD 3-Clause
- Repository: https://github.com/pypdfium2-team/pypdfium2
- Usage: PDF text extraction, tried last

## MATLAB Toolboxes

### Text Analytics Toolbox

- Vendor: The MathWorks, Inc.
- License: Commercial, subject to your MATLAB license agreement
- Usage: Primary PDF text extraction engine via `extractFileText`; also used by topic-map TF-IDF and embedding examples
- Documentation: https://www.mathworks.com/products/text-analytics.html

### Statistics and Machine Learning Toolbox

- Vendor: The MathWorks, Inc.
- License: Commercial, subject to your MATLAB license agreement
- Usage: The topic-map example uses `umap`, `kmeans`, and silhouette values (`pca` and `tsne` are alternatives)
- Documentation: https://www.mathworks.com/products/statistics.html

### Deep Learning Toolbox

- Vendor: The MathWorks, Inc.
- License: Commercial, subject to your MATLAB license agreement
- Usage: Required by the BERT embeddings of the topic-map example
- Documentation: https://www.mathworks.com/products/deep-learning.html

## Example Add-Ons (`examples/` only)

### Text Analytics Toolbox Model for BERT-Base Network

- Source: MathWorks support package, installed from the Add-On Explorer
- Usage: Document embeddings in the topic-map example; not required for the core product
- License: See the license terms shown when you install the support package

## Notes

- AnyResearch itself is released under the [MIT License](LICENSE).
- No third-party algorithms or copyrighted code are embedded in the core `src/` product code.
- The standalone `examples/` area may depend on separately installed MATLAB add-ons that are not shipped in this repository.
- If you redistribute AnyResearch with bundled Python dependencies or external MATLAB add-ons, ensure compliance with their respective licenses and attribution requirements.
