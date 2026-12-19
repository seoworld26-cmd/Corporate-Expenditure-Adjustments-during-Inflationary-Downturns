* Corporate Expenditure Adjustments during Inflationary Downturns: Dividends, Payroll and R&D
* Topic1_Supplementary_Tables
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
log using "results/Topic1_Supplementary_Tables.log", text replace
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

* Required for S17-S20.
capture which xtabond2
if _rc {
    display as error "Install xtabond2: ssc install xtabond2"
    log close
    exit 199
}
which xtabond2

* S1. Distribution of macroeconomic conditions (country-year, not firm-year).
display "TABLE S1: MACROECONOMIC CONDITIONS"
tab high_inflation gdp_contraction if rp_cyt==1
preserve
keep if rp_cyt==1
generate byte rp_condition = 1+high_inflation+2*gdp_contraction
label define shock_condition 1 "Neither" 2 "High inflation only" 3 "GDP contraction only" 4 "Both"
label values rp_condition shock_condition
tab rp_condition
restore

* S2. Sample distribution by economy; firm and firm-year counts plus shares.
display "TABLE S2: SAMPLE DISTRIBUTION BY ECONOMY"
preserve
keep if rp_base
bysort cnt id (year): generate byte rp_firmtag = _n==1
generate byte rp_observation = 1
collapse (sum) firms=rp_firmtag firmyears=rp_observation, by(cnt)
generate double share = 100*firmyears/95752
format share %9.3f
sort cnt
list cnt firms firmyears share, noobs clean
summarize firms firmyears share
restore
sort id year
xtset id year

* S3. Dynamic fixed effects: retain the original lag history outside base.
foreach y of local dvs {
    display "TABLE S3: DYNAMIC FE DV=`y'"
    xtreg `y' L.`y' `macro' `lagcv' i.year if rp_base, fe vce(cluster rp_country)
    lincom `combo'
    test `macro'
}

* S4. Direct downturn FE: ID is included WITHOUT HI and GC.
foreach y of local dvs {
    display "TABLE S4: DIRECT DOWNTURN DV=`y'"
    xtreg `y' inflationary_downturn `lagcv' i.year if rp_base, fe vce(cluster rp_country)
}

* S5. Raw log-growth outcomes; control winsorization unchanged.
foreach y of local growth {
    display "TABLE S5: NONWINSORIZED OUTCOME DV=`y'"
    xtreg `y' `macro' `lagcv' i.year if rp_base, fe vce(cluster rp_country)
    lincom `combo'
    test `macro'
}

* S6. Give each country-year the same total weight (Stage 15).
bysort rp_country year: egen double rp_cell_n = total(rp_base)
generate double rp_cy_weight = 1/rp_cell_n if rp_base
sort id year
xtset id year
foreach y of local dvs {
    display "TABLE S6: COUNTRY-YEAR WEIGHTED DV=`y'"
    areg `y' `macro' `lagcv' i.year if rp_base [aw=rp_cy_weight], absorb(id) vce(cluster rp_country)
    lincom `combo'
}

* S7. Exclude one economy at a time, among economies with a downturn.
levelsof rp_country if rp_base & inflationary_downturn==1, local(shockcountries)
foreach y of local dvs {
    foreach c of local shockcountries {
        local cname : label (rp_country) `c'
        display "TABLE S7: DV=`y' EXCLUDED=`cname'"
        quietly xtreg `y' `macro' `lagcv' i.year if rp_base & rp_country!=`c', fe vce(cluster rp_country)
        lincom inflationary_downturn
        lincom `combo'
    }
}

* S8 and S9. Expenditure and asset growth decomposition regressions.
foreach s in rp_matched rp_stable {
    local tbl = cond("`s'"=="rp_matched","S8","S9")
    foreach y of local decomposition {
        display "TABLE `tbl': DECOMPOSITION SAMPLE=`s' DV=`y'"
        xtreg `y' `macro' `lagcv' i.year if `s', fe vce(cluster rp_country)
        lincom `combo'
        test `macro'
    }
}

* S10. Existing winsorized growth measures on base, matched and stable samples.
foreach s in rp_base rp_matched rp_stable {
    foreach y of local dvs {
        display "TABLE S10: MEASUREMENT SENSITIVITY SAMPLE=`s' DV=`y'"
        xtreg `y' `macro' `lagcv' i.year if `s', fe vce(cluster rp_country)
        lincom `combo'
        test `macro'
    }
}

* S11. Nominal expenditure log-growth contrasts.
foreach s in rp_matched rp_stable {
    foreach y in rp_amt_dp rp_amt_dr rp_amt_pr {
        display "TABLE S11: NOMINAL CONTRAST SAMPLE=`s' DV=`y'"
        xtreg `y' `macro' `lagcv' i.year if `s', fe vce(cluster rp_country)
        lincom `combo'
        test `macro'
    }
}

* S12. Matched alternative R&D measurement and country sensitivity.
* Alternative R&D growth and sample flag are supplied after original construction.
quietly count if rp_rdcommon
assert r(N)==95752
bysort rp_country year: egen double rp_rd_cell = total(rp_rdcommon)
generate double rp_rd_weight = 1/rp_rd_cell if rp_rdcommon
sort id year
xtset id year
foreach y in w_g_rdiassets_final w_g_rdisales {
    display "TABLE S12: FULL MATCHED R&D DV=`y'"
    xtreg `y' `macro' `lagcv' i.year if rp_rdcommon, fe vce(cluster rp_country)
    lincom `combo'
    test `macro'
    display "TABLE S12: EXCLUDING INDIA DV=`y'"
    xtreg `y' `macro' `lagcv' i.year if rp_rdcommon & upper(strtrim(cnt))!="INDIA", fe vce(cluster rp_country)
    lincom `combo'
    test `macro'
    display "TABLE S12: COUNTRY-YEAR WEIGHTED DV=`y'"
    areg `y' `macro' `lagcv' i.year if rp_rdcommon [aw=rp_rd_weight], absorb(id) vce(cluster rp_country)
    lincom `combo'
    test `macro'
}

* S13. Fixed effects regression of expenditure intensity levels.
* The sample indicator incorporates auxiliary-variable availability.
preserve
* The original auxiliary-variable availability rule is embedded in t12_sample.
* The lev_* variables use the original S13 sample-specific 1/99 caps.
quietly count if t12_sample
assert r(N)==107721
local levelcv lev_firm_size lev_leverage lev_profitability lev_sales_growth
foreach y in lev_dividend_assets lev_payroll_assets lev_rdiassets_final {
    display "TABLE S13: EXPENDITURE INTENSITY LEVELS DV=`y'"
    xtreg `y' `macro' `levelcv' i.year if t12_sample, fe vce(cluster rp_country)
    lincom `combo'
    test `macro'
}
restore

* S14. Agency cost moderation: Stage 14B level outcomes and country-year FE.
* Country-year FE absorb HI, GC and ID main effects. Agency proxy is lagged first,
* then winsorized and median-centred on the agency common sample.
* Use preserve so level-based caps do not alter the baseline growth variables.
preserve
egen long rp_cy = group(cnt year)
* Prepared level outcomes, and current/lagged controls from identical original caps.
local leveldvs l14_dividend_assets l14_payroll_assets l14_rdiassets_final
local cv14
local lag14
foreach v of local controls {
    clonevar l14_`v' = w_`v'
    clonevar p14_`v' = p_`v'
    local cv14 `cv14' l14_`v'
    local lag14 `lag14' p14_`v'
}
* The lagged winsorized agency proxy is supplied; center it exactly as before.
quietly count if rp_agcommon
assert r(N)==95752
quietly summarize rp_agw if rp_agcommon, detail
local agmedian = r(p50)
local agiqr = r(p75)-r(p25)
generate double rp_ag = rp_agw-`agmedian'
generate double rp_ha = high_inflation*rp_ag
generate double rp_ga = gdp_contraction*rp_ag
generate double rp_da = inflationary_downturn*rp_ag
generate double rp_lev_gap_dp = l14_dividend_assets-l14_payroll_assets
generate double rp_lev_gap_dr = l14_dividend_assets-l14_rdiassets_final
generate double rp_lev_gap_pr = l14_payroll_assets-l14_rdiassets_final
local agoutcomes `leveldvs' rp_lev_gap_dp rp_lev_gap_dr rp_lev_gap_pr
sort id year
xtset id year
foreach y of local agoutcomes {
    display "TABLE S14 PANEL A: DIRECT COUNTRY-YEAR FE DV=`y'"
    quietly areg `y' rp_ag rp_da `lag14' i.rp_cy if rp_agcommon, absorb(id) vce(cluster rp_country)
    display "OBSERVATIONS=" e(N) " OVERALL R2=" e(r2)
    foreach v in rp_ag rp_da `lag14' {
        lincom `v'
    }
    display "IQR MODERATION EFFECT"
    lincom (`agiqr')*rp_da
    display "TABLE S14 PANEL B: EXPANDED COUNTRY-YEAR FE DV=`y'"
    quietly areg `y' rp_ag rp_ha rp_ga rp_da `lag14' i.rp_cy if rp_agcommon, absorb(id) vce(cluster rp_country)
    display "OBSERVATIONS=" e(N) " OVERALL R2=" e(r2)
    foreach v in rp_ag rp_ha rp_ga rp_da `lag14' {
        lincom `v'
    }
    test rp_ha rp_ga rp_da
    lincom rp_ha+rp_ga+rp_da
    lincom (`agiqr')*(rp_ha+rp_ga+rp_da)
}
* Save agency-specific prepared data to a TEMPORARY file for S16.
tempfile agencydata
save `agencydata', replace
restore

* S15. Wild cluster bootstrap tests (Stages 15, 16, 19).
* The table contains repeated tests; identical specifications run only once
* where the result is not needed separately. Seed reset for each test.
local bootopts cluster(rp_country) reps(9999) seed(20261207) weight(webb) nograph
foreach y of local alloutcomes {
    display "TABLE S15: FULL DIRECT BOOTSTRAP DV=`y'"
    quietly areg `y' inflationary_downturn `lagcv' i.year if rp_base, absorb(id) vce(cluster rp_country)
    boottest inflationary_downturn, `bootopts'
    display "TABLE S15: FULL EXPANDED BOOTSTRAP DV=`y'"
    quietly areg `y' `macro' `lagcv' i.year if rp_base, absorb(id) vce(cluster rp_country)
    boottest inflationary_downturn, `bootopts'
    boottest `combo'=0, `bootopts'
}
foreach s in rp_matched rp_stable {
    foreach y of local dvs {
        display "TABLE S15: MEASUREMENT BOOTSTRAP SAMPLE=`s' DV=`y'"
        quietly areg `y' `macro' `lagcv' i.year if `s', absorb(id) vce(cluster rp_country)
        foreach x of local macro {
            boottest `x', `bootopts'
        }
        boottest `combo'=0, `bootopts'
    }
    foreach y in amount1 amount2 amount3 rp_assetgrowth rp_amt_dp rp_amt_dr rp_amt_pr {
        display "TABLE S15: DECOMPOSITION BOOTSTRAP SAMPLE=`s' DV=`y'"
        quietly areg `y' `macro' `lagcv' i.year if `s', absorb(id) vce(cluster rp_country)
        boottest `combo'=0, `bootopts'
    }
}
foreach y of local dvs {
    display "TABLE S15: FULL JOINT MACRO TEST DV=`y'"
    quietly areg `y' `macro' `lagcv' i.year if rp_base, absorb(id) vce(cluster rp_country)
    boottest `macro', `bootopts'
}
foreach y in w_g_rdiassets_final w_g_rdisales {
    display "TABLE S15: R&D MEASUREMENT BOOTSTRAP DV=`y'"
    quietly areg `y' `macro' `lagcv' i.year if rp_rdcommon, absorb(id) vce(cluster rp_country)
    foreach x of local macro {
        boottest `x', `bootopts'
    }
    boottest `combo'=0, `bootopts'
    boottest `macro', `bootopts'
}

* S16. Agency cost moderation and level-based baseline bootstrap (Stage 14B).
preserve
use `agencydata', clear
xtset id year
foreach y of local agoutcomes {
    display "TABLE S16 B1: DIRECT FE CURRENT CONTROLS DV=`y'"
    quietly areg `y' inflationary_downturn `cv14' i.year if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest inflationary_downturn, `bootopts'
    display "TABLE S16 B2: DIRECT FE LAGGED CONTROLS DV=`y'"
    quietly areg `y' inflationary_downturn `lag14' i.year if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest inflationary_downturn, `bootopts'
    display "TABLE S16 B3: EXPANDED FE CURRENT CONTROLS DV=`y'"
    quietly areg `y' `macro' `cv14' i.year if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest inflationary_downturn, `bootopts'
    boottest `combo'=0, `bootopts'
    display "TABLE S16 B4: DIRECT AGENCY MODERATION DV=`y'"
    quietly areg `y' inflationary_downturn rp_ag rp_da `lag14' i.year if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest rp_da, `bootopts'
    display "TABLE S16 B5: EXPANDED AGENCY MODERATION DV=`y'"
    quietly areg `y' `macro' rp_ag rp_ha rp_ga rp_da `lag14' i.year if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest rp_da, `bootopts'
    boottest rp_ha+rp_ga+rp_da=0, `bootopts'
    display "TABLE S16 B6: DIRECT COUNTRY-YEAR FE MODERATION DV=`y'"
    quietly areg `y' rp_ag rp_da `lag14' i.rp_cy if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest rp_da, `bootopts'
    display "TABLE S16 B7: EXPANDED COUNTRY-YEAR FE MODERATION DV=`y'"
    quietly areg `y' rp_ag rp_ha rp_ga rp_da `lag14' i.rp_cy if rp_agcommon, absorb(id) vce(cluster rp_country)
    boottest rp_da, `bootopts'
    boottest rp_ha+rp_ga+rp_da=0, `bootopts'
}
restore

* S17-S19. GMM specifications: 16 models for each expenditure outcome.
* Year dummies match original code, with 2018 as the omitted estimation year.
* Retain pre-sample histories, including nonmissing lags outside base.
local yd
forvalues yr=2019/2025 {
    generate byte rp_yr`yr' = year==`yr'
    local yd `yd' rp_yr`yr'
}
local tbl=16
foreach y of local dvs {
    local ++tbl
    local modelid=0
    foreach estimator in system difference {
        local eqopt
        local iveq both
        if "`estimator'"=="difference" {
            local eqopt noleveleq
            local iveq diff
        }
        foreach transformation in FD FOD {
            local transopt
            if "`transformation'"=="FOD" {
                local transopt orthogonal
            }
            foreach step in 1 2 {
                local stepopt
                if `step'==2 {
                    local stepopt twostep
                }
                foreach lagrange in "2 3" "3 4" {
                    local ++modelid
                    display "TABLE S`tbl': M`modelid' DV=`y' EST=`estimator' TRANSFORM=`transformation' STEP=`step' DV LAGS=`lagrange'"
                    capture noisily xtabond2 `y' L.`y' `macro' `lagcv' `yd' if rp_base, gmmstyle(`y', laglimits(`lagrange') collapse) gmmstyle(`lagcv', laglimits(1 2) collapse) ivstyle(`macro', equation(diff)) ivstyle(`yd', equation(`iveq')) `eqopt' `transopt' `stepopt' robust cluster(rp_country) small artests(3)
                    local rc = _rc
                    if `rc'!=0 {
                        display as error "GMM FAILED: S`tbl' M`modelid', return code `rc'"
                        continue
                    }
                    display "AR1=" e(ar1p) " AR2=" e(ar2p) " AR3=" e(ar3p)
                    display "HANSEN=" e(hansenp) " HANSEN DF=" e(hansen_df) " SARGAN=" e(sarganp)
                    display "INSTRUMENTS=" e(j) " FIRMS=" e(N_g) " OBS=" e(N)
                    * Difference-in-Hansen subset tests are printed by xtabond2.
                    capture noisily lincom `combo'
                    capture noisily test `macro'
                }
            }
        }
    }
}

* S20. GMM sensitivity analyses: stable relative scale and excluding India.
* S20 uses the stable-history indicator and the economy exclusion to define
* the respective estimation and instrument histories in memory. The supplied
* dataset is unchanged; preserve/restore isolates the two sensitivity samples.
* Each panel has 6 models: one-/two-step System GMM, FOD, DV lags 2-3.
generate byte rp_noindia = rp_base==1 & upper(strtrim(cnt))!="INDIA"
foreach treatment in rp_stable rp_noindia {
    preserve
    if "`treatment'"=="rp_stable" {
        local sample rp_stable
        foreach y of local dvs {
            replace `y' = . if rp_stablehistory!=1
        }
    }
    if "`treatment'"=="rp_noindia" {
        local sample rp_noindia
        drop if upper(strtrim(cnt))=="INDIA"
    }
    sort id year
    xtset id year
    local modelid=0
    foreach y of local dvs {
        foreach step in 1 2 {
            local ++modelid
            local stepopt
            if `step'==2 {
                local stepopt twostep
            }
            display "TABLE S20: SAMPLE=`treatment' M`modelid' DV=`y' STEP=`step'"
            capture noisily xtabond2 `y' L.`y' `macro' `lagcv' `yd' if `sample', gmmstyle(`y', laglimits(2 3) collapse) gmmstyle(`lagcv', laglimits(1 2) collapse) ivstyle(`macro', equation(diff)) ivstyle(`yd', equation(both)) orthogonal `stepopt' robust cluster(rp_country) small artests(3)
            local rc = _rc
            if `rc'!=0 {
                display as error "GMM S20 FAILED: `treatment' M`modelid', return code `rc'"
                continue
            }
            display "AR1=" e(ar1p) " AR2=" e(ar2p) " AR3=" e(ar3p)
            display "HANSEN=" e(hansenp) " HANSEN DF=" e(hansen_df) " SARGAN=" e(sarganp)
            display "INSTRUMENTS=" e(j) " FIRMS=" e(N_g) " OBS=" e(N)
            capture noisily lincom `combo'
            capture noisily test `macro'
        }
    }
    restore
}

display "SUPPLEMENTARY TABLES S1-S20 REPLICATION ATTEMPTS COMPLETED"
log close
