* Corporate Expenditure Adjustments during Inflationary Downturns: Dividends, Payroll and R&D
* Topic1_Main_Tables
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
log using "results/Topic1_Main_Tables.log", text replace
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

* Required user-written command: install once if it is missing.
capture which boottest
if _rc {
    display as error "Install boottest: ssc install boottest"
    log close
    exit 199
}
which boottest

* ============================================================
* TABLE 1. Variable definitions and measurements (documentation)
* ============================================================
* DIVG, PAYG, RDIG = annual log differences of original expenditure/asset ratios.
* HI = existing high_inflation indicator (threshold 4.84488 percent).
* GC = existing gdp_contraction indicator (GDP growth below zero).
* ID = HI x GC, using the supplied indicators.
* SIZE = existing firm_size (log assets), LEV = existing leverage (debt/assets),
* ROA = existing profitability (percentage units), SG = existing sales_growth.
* Four controls winsorized on eligible sample and lagged one year.
* RDSG = annual log difference of rdisales_final; supplementary analysis.
* AC = existing agency_cost_proxy (SG&A/sales); supplementary analysis.
* Prepared decomposition: nominal log expenditure changes and log asset changes.
display "TABLE 1: VARIABLE DEFINITIONS AND MEASUREMENTS"
describe `dvs' `growth' `macro' `lagcv' w_g_rdisales rp_agw `decomposition'

* ============================================================
* TABLE 2. Descriptive statistics
* ============================================================
display "TABLE 2: DESCRIPTIVE STATISTICS"
tabstat `dvs' `macro' `lagcv' if rp_base, statistics(n mean sd min max p50 p25 p75) columns(statistics) format(%12.3f)

* ============================================================
* TABLE 3. Pearson correlation matrix
* ============================================================
display "TABLE 3: PEARSON CORRELATION MATRIX"
pwcorr `dvs' `macro' `lagcv' if rp_base, sig obs

* ============================================================
* TABLES 4 AND 5. Static FE and conditional associations
* ============================================================
* Main models use country-clustered inference and firm/year fixed effects.
* Store conventional p-values for Table 8 BEFORE running bootstrap models.
matrix T8 = J(5,3,.)
matrix colnames T8 = DIVG PAYG RDIG
local j=0
foreach y of local dvs {
    local ++j
    display "TABLE 4: STATIC FE, DV=`y'"
    xtreg `y' `macro' `lagcv' i.year if rp_base, fe vce(cluster rp_country)
    display "TABLE 5: HI WITHOUT GC"
    lincom high_inflation
    display "TABLE 5: GC WITHOUT HI"
    lincom gdp_contraction
    display "TABLE 5: HI DURING CONTRACTION"
    lincom high_inflation+inflationary_downturn
    display "TABLE 5: GC DURING HIGH INFLATION"
    lincom gdp_contraction+inflationary_downturn
    display "TABLES 4/5: COMBINED DOWNTURN (B1+B2+B3)"
    lincom `combo'
    matrix T8[4,`j'] = r(p)
    display "TABLE 4: JOINT MACROECONOMIC TEST"
    test `macro'
    matrix T8[1,`j'] = r(p)
}

* ============================================================
* TABLE 6. Comparative expenditure adjustment regressions
* ============================================================
foreach y in rp_gap_dp rp_gap_dr rp_gap_pr {
    display "TABLE 6: COMPARATIVE FE, DV=`y'"
    xtreg `y' `macro' `lagcv' i.year if rp_base, fe vce(cluster rp_country)
    lincom `combo'
    test `macro'
}

* ============================================================
* TABLE 7. Expenditure and asset growth decomposition
* ============================================================
* Table 7 reports combined coefficients from the seven separate models.
* Reconstructed ratio growth and nominal amount growth are NOT winsorized.
foreach s in rp_matched rp_stable {
    foreach y of local decomposition {
        display "TABLE 7: SAMPLE=`s' DV=`y'"
        quietly xtreg `y' `macro' `lagcv' i.year if `s', fe vce(cluster rp_country)
        display "OBSERVATIONS=" e(N) " FIRMS=" e(N_g)
        lincom `combo'
    }
}

* ============================================================
* TABLE 8. Wild cluster bootstrap and Holm adjustment
* ============================================================
* Stage 15 and 19: areg with firm absorption; same sample and regressors.
* Replicate 9,999 draws, Webb weights and seed 20261207 for EACH test.
local j=0
foreach y of local dvs {
    local ++j
    display "TABLE 8: BOOTSTRAP DV=`y'"
    quietly areg `y' `macro' `lagcv' i.year if rp_base, absorb(id) vce(cluster rp_country)
    boottest `macro', cluster(rp_country) reps(9999) seed(20261207) weight(webb) nograph
    matrix T8[2,`j'] = r(p)
    boottest inflationary_downturn, cluster(rp_country) reps(9999) seed(20261207) weight(webb) nograph
    matrix T8[3,`j'] = r(p)
    boottest `combo'=0, cluster(rp_country) reps(9999) seed(20261207) weight(webb) nograph
    matrix T8[5,`j'] = r(p)
}
* Holm step-down adjustment across ONLY the three combined-shock bootstrap tests.
preserve
clear
quietly set obs 3
generate byte outcome = _n
generate double rawp = .
forvalues j=1/3 {
    quietly replace rawp = T8[5,`j'] in `j'
}
assert inrange(rawp,0,1)
sort rawp
generate double holm = min(1,(4-_n)*rawp)
quietly replace holm = max(holm,holm[_n-1]) if _n>1
sort outcome
mkmat holm, matrix(holmcol)
restore
matrix T8 = T8 \ holmcol'
matrix rownames T8 = joint_conventional joint_bootstrap interaction_bootstrap combined_conventional combined_bootstrap combined_Holm
matrix colnames T8 = DIVG PAYG RDIG
matlist T8, format(%12.3f)

display "MAIN TABLES 1-8 REPLICATION COMPLETED"
log close
