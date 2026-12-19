* Topic 1: run the prepared-analysis replication package.
* In Stata, cd to the folder containing the supplied DTA and this do-file.
capture log close
clear all
set more off
capture confirm file "Topic1_Final_Analysis.dta"
if _rc {
    display as error "Set Stata's working directory to the extracted package folder."
    exit 601
}
foreach dep in boottest xtabond2 {
    capture which `dep'
    if _rc {
        display as error "Required package missing: `dep'. Install it with ssc install `dep'"
        exit 199
    }
}
capture mkdir "results"
log using "results/Topic1_Run_All_Check.log", text replace
about
which boottest
which xtabond2
log close
do "01_Data_Preparation.do"
do "02_Main_Tables.do"
do "03_Supplementary_Tables.do"
