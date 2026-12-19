TOPIC 1 — PREPARED-ANALYSIS REPLICATION PACKAGE
Corporate Expenditure Adjustments during Inflationary Downturns: Dividends, Payroll and R&D
Humanities and Social Sciences Communications

PURPOSE
This package starts from the prepared analysis data. It contains only the
constructed estimation variables, sample indicators, panel identifiers, and
winsorized model inputs required by the main and supplementary analyses.
No raw financial statement amounts, vendor field codes, original security
codes, company names, unrelated controls, or raw macroeconomic series are
included. The original pre-winsorization log-growth measures are retained
because Supplementary Table S5 explicitly reports estimates without outcome
winsorization. The original firm identifier is a numerical panel key; removing
company names does not guarantee anonymity or give permission to redistribute
proprietary derived data.

FILES
Topic1_Final_Analysis.dta       Final prepared inputs, Stata 14+ format
00_Run_All.do                   Master runner, all tables
01_Data_Preparation.do          Checks the prepared dataset; no raw reconstruction
02_Main_Tables.do               Main Tables 1–8 (including wild cluster bootstrap)
03_Supplementary_Tables.do      Supplementary S1–S20 (including 60 GMM models)
Variable_Definitions.tsv        Column-level dictionary
Verification_Report.txt        Independent checks against original Stata logs
Source_Consistency_Notes.txt    Previously observed source consistency caveats

HOW TO RUN
1. Extract this ZIP. Place all files in the same folder.
2. In Stata, set the working directory to that folder, for example:
       cd "/path/to/Topic1_Final_Replication"
   Do not use the authors' original personal file path.
3. If not already installed, install the required user-written packages:
       ssc install boottest
       ssc install xtabond2
4. Run:
       do "00_Run_All.do"
   Or run any of the three numbered stage scripts independently.
   Each stage loads Topic1_Final_Analysis.dta directly. Outputs are written
   to results/ in distinct text logs. The input dataset is not overwritten.
   The master checks installed dependencies and records their versions.
   The output consists of estimation logs, not automatically typeset tables.
   Bootstrap and GMM estimation may take some time.

DATA AND SAMPLE
119,690 rows: 11,969 firms x 10 observations (2016–2025); 60 economies.
53 columns. Main common sample: 95,752 observations, 11,969 firms and
60 countries (2018–2025). The extra source history must remain in the
dataset because lagged dependent variables, controls, and dynamic GMM
instruments use pre-estimation histories. All sample flags are taken from
the original definitions; do not drop rows before estimation.

Other sample counts:
  Matched decomposition:         95,735
  Stable relative scale:          88,182
  Matched alternative R&D:        95,752
  Level model S13:               107,721
  Agency moderation S14/S16:      95,752
  Baseline excluding India:       79,968

MEASUREMENT AND PREPARATION HISTORY
- DIVG, PAYG, RDIG: annual natural log changes in the previously reported
  dividend/assets, payroll/assets and R&D/assets measures, winsorized at
  the 1st and 99th percentiles on the common baseline sample. The
  nonwinsorized constructed growth measures are retained for S5.
- HI: existing dummy equal to one for inflation above 4.84488 percent.
  GC: existing dummy equal to one for negative GDP growth.
  ID: HI multiplied by GC, using the supplied binary indicators.
- Firm size (log assets), leverage, ROA (percentage units) and annual sales
  growth: original study measures winsorized at the 1st and 99th percentiles
  on the eligible sample, then lagged one year for the baseline models.
  The current capped controls also support the level-model robustness tests.
- Decomposition outcomes: annual log nominal dividend, payroll, R&D and
  asset growth; reconstructed intensity growth equals nominal expenditure
  growth minus asset growth. No additional winsorization is applied to
  the decomposition outcomes. The matched flag requires availability of
  all three reconstructed outcomes, amount changes, asset growth and
  relative scale flags. The stable flag further requires all three
  absolute changes in relative log scale to be no larger than 0.01.
  Stable-history flags outside the baseline are retained for S20 so the
  estimation and instrument histories reflect the specified robustness
  sample. S20 restrictions apply only in memory, not to the supplied DTA.
- S12: alternative R&D/sales log growth winsorized on the matched R&D
  sample at the 1st and 99th percentiles.
- S13: original broader level sample requires availability of expenditure
  ratios, alternative R&D/sales ratio, current controls, macro indicators,
  tangibility, current and lagged agency proxy, lagged cash holdings,
  liquidity, board size and audit committee indicator. Only the resulting
  selection flag and winsorized outcomes/controls are supplied; none of
  the auxiliary fields is used as a regressor in S13.
- S14 and S16: outcome levels winsorized on the original eligible sample;
  current and lagged controls use the same eligible-sample caps. The
  agency proxy (absolute SG&A/sales according to the original variable
  label) was lagged and winsorized at 1/99 on the common agency sample.
  The scripts median-center the capped proxy, compute its interaction
  terms and IQR, and construct country-year fixed effects.
- Remaining deterministic transformations (country-year weights,
  contrasts for S14, year dummies, sample tags, and exclusion indicators)
  are calculated in the do-files, as in the original analysis.

VALIDATION AND LIMITATIONS
This dataset was built from the authors' Stata-generated Topic1_Analysis_Data.dta.
38 existing model-input/identifier/sample columns were copied without changing
any values. The 15 additional prepared fields for S12–S14 were constructed
from that same intermediate file with the original sample rules and Stata's
percentile convention. All 53 final columns were reread from the exported
DTA with exact agreement to their prepared values; no firm-year keys were
duplicated. 127 independently calculated fixed-effects models including
577 slope coefficients/linear contrasts agreed with the original Stata log
estimates to printed precision (largest absolute difference about 1.53e-7).
All estimation, contrast and test command lines in the revised main and
supplementary scripts are identical to the previously completed scripts.
The 60 GMM specifications and wild cluster bootstrap use the original
settings, seeds, histories and sample definitions. The new prepared-data
scripts have not been executed in Stata in this environment; run the master
file and compare all output logs, especially bootstrap and GMM, before
submitting. This is a prepared-analysis replication package, not a reconstruction
of the upstream extraction, cleaning or source-ratio derivation process.

DATA PROVENANCE AND ACCESS
The underlying source is the harmonized HSS_Three_Topics_Analysis.dta.
The original source data, extraction history and vendor license details
are not included. Source consistency notes document discrepancies identified
in the underlying data. The prepared values and original sample selections
have been preserved, not revised or corrected for those discrepancies.
Numerical replication does not establish measurement validity. Investigate
and disclose material source issues before submission.
Check whether the journal accepts prepared analysis data and whether data
provider permissions allow sharing even derived or anonymized data. If
additional source access is required, arrange it with the editor and
describe applicable access restrictions in the Data Availability Statement.

