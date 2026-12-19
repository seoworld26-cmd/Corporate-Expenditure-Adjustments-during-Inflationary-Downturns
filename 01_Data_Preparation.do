* Corporate Expenditure Adjustments during Inflationary Downturns: Dividends, Payroll and R&D
* Topic1_Data_Preparation
* Prepared-analysis replication. All original model specifications are preserved.
* Set Stata's working directory to the extracted folder before running.
capture log close
set more off
set linesize 255
capture confirm file "Topic1_Final_Analysis.dta"
if _rc {
    display as error "Change working directory to the folder containing Topic1_Final_Analysis.dta."
    exit 601
}
capture mkdir "results"
log using "results/Topic1_Data_Preparation.log", text replace
use "Topic1_Final_Analysis.dta", clear
isid id year
sort id year
xtset id year

* The supplied dataset contains the prepared inputs; no raw accounting fields are needed.
local controls firm_size leverage profitability sales_growth
local macro high_inflation gdp_contraction inflationary_downturn
local combo high_inflation+gdp_contraction+inflationary_downturn
local growth g_dividend_assets g_payroll_assets g_rdiassets_final
local dvs w_g_dividend_assets w_g_payroll_assets w_g_rdiassets_final
local lagcv p_firm_size p_leverage p_profitability p_sales_growth
local alloutcomes `dvs' rp_gap_dp rp_gap_dr rp_gap_pr
local decomposition recon1 recon2 recon3 amount1 amount2 amount3 rp_assetgrowth
* Sample flags were prepared on the original histories, not on a restricted sample.
quietly count if rp_base
assert r(N)==95752
quietly count if rp_matched
assert r(N)==95735
quietly count if rp_stable
assert r(N)==88182
assert inrange(year,2018,2025) if rp_base
assert inlist(high_inflation,0,1) & inlist(gdp_contraction,0,1) if rp_base
assert inflationary_downturn==high_inflation*gdp_contraction if rp_base
egen byte rp_ft = tag(id) if rp_base
egen byte rp_ct = tag(rp_country) if rp_base
egen byte rp_cyt = tag(rp_country year) if rp_base
quietly count if rp_ft==1
assert r(N)==11969
quietly count if rp_ct==1
assert r(N)==60
quietly count if rp_cyt==1
assert r(N)==480
sort id year
xtset id year

* Prepared data validation only; construction and winsorization already completed.
assert _N==119690
assert inrange(year,2016,2025)
foreach s in rp_base rp_matched rp_stable rp_stablehistory rp_rdcommon t12_sample rp_agcommon {
    assert inlist(`s',0,1)
}
assert rp_stable<=rp_matched & rp_matched<=rp_base
assert rp_stable==rp_matched*rp_stablehistory
assert rp_rdcommon<=rp_base
quietly count if rp_rdcommon
assert r(N)==95752
quietly count if t12_sample
assert r(N)==107721
quietly count if rp_agcommon
assert r(N)==95752
assert abs(rp_gap_dp-(w_g_dividend_assets-w_g_payroll_assets))<1e-12 if rp_base
assert abs(rp_gap_dr-(w_g_dividend_assets-w_g_rdiassets_final))<1e-12 if rp_base
assert abs(rp_gap_pr-(w_g_payroll_assets-w_g_rdiassets_final))<1e-12 if rp_base
assert abs(recon1-(amount1-rp_assetgrowth))<1e-6 if rp_matched
assert abs(recon2-(amount2-rp_assetgrowth))<1e-6 if rp_matched
assert abs(recon3-(amount3-rp_assetgrowth))<1e-6 if rp_matched
describe
tabstat `dvs' `macro' `lagcv' if rp_base, statistics(n mean sd min max p50 p25 p75) columns(statistics) format(%12.3f)
display "DATA VALIDATION COMPLETED. Supplied DTA unchanged."
log close
