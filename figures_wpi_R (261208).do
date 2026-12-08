/**************************************************************************
 Project: PatentClock (WPI REVISION R1 version)
 Purpose: Figures 1-3 as SEPARATE files. Changes vs figures_wpi (260903).do:
   - Figure 2 [R2-(6)]: overlapping >=12 / >=24 lines replaced by a
     STACKED area of mutually exclusive bands: 12-24 months (inclusive
     of exactly 24) and strictly more than 24 months; combined height =
     share with gap >= 12 months, so the 27% -> 67% headline remains
     visible. Annotation added.
   - Figure 3 [R2-(8)]: recolored so the three continuation types share
     one warm (orange) family while foreign priority is dark navy and
     provisional is teal; thin white seams between bands.
   - Figure 1: unchanged.
 Author:  Kyoungah Noh · 2026-12-08
 Input:   claude_outputs/patent_priority_v3_`vintage'.dta
 Output:  claude_outputs/R&R/Figure_1.pdf/.png
          claude_outputs/R&R/Figure_2.pdf/.png
          claude_outputs/R&R/Figure_3.pdf/.png

 Cross-check targets (unchanged):
   - Analysis N (application rows, QC-clean, dm>=0) = 7,825,523
   - Share with priority earlier than filing month   = 65.2%
   - dm==0 share = 35% ; dm==12 spike = 28%
   - Skipped: 687 QC-flagged, 0 negative-gap patents
**************************************************************************/

clear
cd "/Users/knoh/Desktop/i3 work"
local vintage 250319
local outdir "claude_outputs/R&R"

use "claude_outputs/patent_priority_v3_`vintage'.dta", clear

////////////////////////////////////////////////////////////
* 1) Patent-level analysis frame (one row per patent)
////////////////////////////////////////////////////////////

bys patent_id (family_order): gen etype = fam_doc_type[1]

keep if fam_doc_type=="application"
drop if qc_flag!=""                          // expect 687 drops

gen pdd = date(priority_date, "YMD")
gen fdd = date(fam_doc_date, "YMD")          // application filing date
gen dm  = (year(fdd)*12 + month(fdd)) - (year(pdd)*12 + month(pdd))
assert dm >= 0
gen fy  = year(fdd)

count
di as res "Analysis N = " r(N) "  (target 7,825,523)"
qui count if dm>0
di as res "Share priority < filing month = " %4.1f 100*r(N)/_N "%  (target 65.2)"

gen src = ""
replace src = "none"    if priority_date==fam_doc_date
replace src = "foreign" if src=="" & foreign_filing_date==priority_date
replace src = "PRO"     if src=="" & etype=="us-provisional-application"
replace src = "CON"     if src=="" & etype=="continuation"
replace src = "CIP"     if src=="" & etype=="continuation-in-part"
replace src = "DIV"     if src=="" & etype=="division"

tempfile analysis
save `analysis'

////////////////////////////////////////////////////////////
* 2) Figure 1: distribution of the priority-filing gap (unchanged)
////////////////////////////////////////////////////////////

use `analysis', clear
gen dmb = cond(dm>60, 61, dm)
contract dmb
egen tot = total(_freq)
gen share = 100*_freq/tot

twoway (bar share dmb, barwidth(0.85) color("42 120 214")) ///
       (pci 33.3 2.6 34.8 0.7, lcolor(gs10) lwidth(thin)) ///
       (pci 26.3 15.9 27.6 12.7, lcolor(gs10) lwidth(thin)), ///
    text(32 3.0 "same month" "35%", ///
         placement(e) size(small) color(gs5) justification(left)) ///
    text(24.5 16.3 "12-month spike: 28%" "(provisional & Paris Convention" "priority window)", ///
         placement(e) size(small) color(gs5) justification(left)) ///
    text(34 61 "65% of patents have a priority date" "earlier than their filing month", ///
         placement(w) size(small) color(gs5) justification(right)) ///
    xlabel(0 6 12 18 24 36 48 61 "60+", labsize(small)) ///
    ylabel(0(5)35, angle(0) labsize(small)) ///
    xtitle("Months between earliest priority date and application filing date", size(small)) ///
    ytitle("Share of patents (%)", size(small)) ///
    legend(off) ///
    graphregion(color(white)) plotregion(margin(small)) ///
    xsize(10) ysize(5.5) ///
    name(fig1, replace)

graph export "`outdir'/Figure_1.pdf", replace
graph export "`outdir'/Figure_1.png", replace width(2400)

////////////////////////////////////////////////////////////
* 3) Figure 2 [REVISED, R2-(6)]: stacked mutually exclusive bands
*    lower band = gap 12-24 months; upper band = gap > 24 months;
*    combined height = share with gap >= 12 months (27% -> 67%)
////////////////////////////////////////////////////////////

use `analysis', clear
keep if inrange(fy, 1980, 2022)
gen b1224 = 100*(dm>=12 & dm<=24)            // 12-24 months (inclusive of 24)
gen b24p  = 100*(dm>24)                      // strictly more than 24 months
collapse (mean) b1224 b24p, by(fy)
gen c1 = b1224
gen c2 = c1 + b24p                           // = share with gap >= 12 mo.

* headline values for the annotation (printed for cross-check)
qui sum c2 if fy==1980
local v80 : di %2.0f r(mean)
qui sum c2 if fy==2022
local v22 : di %2.0f r(mean)
di as res "ge12 1980 = `v80'% (target 27) ; ge12 2022 = `v22'% (target 67)"

twoway (area c2 fy, color("235 104 52") lcolor(white) lwidth(vthin))  ///
       (area c1 fy, color("42 120 214") lcolor(white) lwidth(vthin)), ///
    text(73 2003 "combined height = share with gap ≥ 12 months" "(`v80'% in 1980 → `v22'% in 2022)", ///
         placement(e) size(small) color(gs5) justification(left)) ///
    xlabel(1980(10)2020, labsize(small)) ylabel(0(20)80, angle(0) labsize(small)) ///
    xtitle("Application filing year", size(small)) ///
    ytitle("Share of patents (%)", size(small)) ///
    legend(order(2 "gap 12–24 mo." 1 "gap > 24 mo.") ring(0) pos(11) cols(1) size(small) region(lstyle(none))) ///
    graphregion(color(white)) ///
    xsize(7.5) ysize(5.5) ///
    name(fig2, replace)

graph export "`outdir'/Figure_2.pdf", replace
graph export "`outdir'/Figure_2.png", replace width(2400)

////////////////////////////////////////////////////////////
* 4) Figure 3 [REVISED, R2-(8)]: recolored for contrast
*    gray = no claim ; NAVY = foreign ; TEAL = provisional ;
*    ORANGE family = CON / CIP / DIV (three shades); white seams
////////////////////////////////////////////////////////////

use `analysis', clear
keep if inrange(fy, 1980, 2022)
gen n = 1
collapse (count) n, by(fy src)
bys fy: egen tot = total(n)
gen share = 100*n/tot
keep fy src share
reshape wide share, i(fy) j(src) string
foreach s in none foreign PRO CON CIP DIV {
    capture confirm variable share`s'
    if _rc gen share`s' = 0
    replace share`s' = 0 if missing(share`s')
}
* cumulative stack: none -> foreign -> PRO -> CON -> CIP -> DIV
gen c1 = sharenone
gen c2 = c1 + shareforeign
gen c3 = c2 + sharePRO
gen c4 = c3 + shareCON
gen c5 = c4 + shareCIP
gen c6 = c5 + shareDIV

twoway (area c6 fy, color("250 190 140") lcolor(white) lwidth(vthin)) ///
       (area c5 fy, color("242 142 85")  lcolor(white) lwidth(vthin)) ///
       (area c4 fy, color("200 85 20")   lcolor(white) lwidth(vthin)) ///
       (area c3 fy, color("30 150 130")  lcolor(white) lwidth(vthin)) ///
       (area c2 fy, color("20 55 110")   lcolor(white) lwidth(vthin)) ///
       (area c1 fy, color(gs13)          lcolor(white) lwidth(vthin)), ///
    xlabel(1980(10)2020, labsize(small)) ylabel(0(20)100, angle(0) labsize(small)) ///
    xtitle("Application filing year", size(small)) ///
    ytitle("Share of patents (%)", size(small)) ///
    legend(order(6 "No earlier claim" 5 "Foreign priority" 4 "Provisional" 3 "Continuation" 2 "Cont.-in-part" 1 "Division") ///
           size(vsmall) cols(3) pos(6) region(lstyle(none))) ///
    graphregion(color(white)) ///
    xsize(7.5) ysize(5.5) ///
    name(fig3, replace)

graph export "`outdir'/Figure_3.pdf", replace
graph export "`outdir'/Figure_3.png", replace width(2400)

di as res "Done: Figure_1/2/3 (.pdf + .png) written to claude_outputs/R&R"
