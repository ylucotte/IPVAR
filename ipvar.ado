*! ipvar 0.4.3 27dec2026
program define ipvar, eclass sortpreserve
    version 19.0
    if replay() {
        if "`e(cmd)'"!="ipvar" error 301
        syntax [, NODISPLAY]
        _ipvar19_results `nodisplay'
        if e(has_irf)==1 _ipvar19_irfresults
        exit
    }
    local origcmd `"ipvar `0'"'
    // Parse NOFE separately: when FE and NOFE appear in the same syntax
    // declaration, Stata can return/overwrite their option in the same macro.
    // Leave all other options, including explicit FE, to the main parser.
    syntax varlist(numeric min=2) [if] [in] [, NOFE *]
    local nofe_requested = ("`nofe'" != "" | "`fe'" == "nofe")
    if `nofe_requested' {
        local 0 `"`varlist' `if' `in', `options'"'
    }
    syntax varlist(numeric min=2) [if] [in], LAGS(integer) ///
        [INTERact(varlist numeric ts) EXOG(varlist numeric ts) ///
         FE ZCONTROL HOMINTERC(integer 0) RESTRICT(name) NODISPLAY ///
         IMPulse(name) RESPonse(name) ///
         CONDition(string) PERcentiles(numlist min=2 max=2 >=0 <=100) ///
         AT(numlist min=2 max=2) SCENarios(name) HORizon(integer 20) ///
         SHOCKsize(real 1) STDSHOCK CUMulative BOOTstrap(string) CITYpe(string) ///
         REPS(integer 1000) Level(real 95) CENter(string) ///
         REFit(string) BIAScorrect(string) BLOCKlength(integer 0) ///
         SEED(integer -1) STABLEONLY NOGRAPH MODE(string) ///
         VERTICAL HORIZONTAL PLOTFROM(integer 0) SAVING(string) DRAWSAVING(string) REPLACE NAME(name)]
    if missing(`lags') | `lags' < 1 {
        di as err "lags() must be a positive integer"
        exit 198
    }
    if "`fe'" != "" & `nofe_requested' {
        di as err "specify fe or nofe, not both"
        exit 198
    }
    local usefe = !`nofe_requested'
    local zcontrolflag = ("`zcontrol'" != "")
    local q : word count `varlist'
    local nz : word count `interact'
    if `zcontrolflag' & !`nz' {
        di as err "zcontrol requires interact()"
        exit 198
    }

    if `hominterc'<0 | `hominterc'>`q' | (`hominterc'>0 & !`zcontrolflag') {
        di as err "hominterc() must be between 0 and the number of equations, and requires zcontrol if positive."
        exit 198
    }

    local doirf = ("`impulse'"!="" & "`response'"!="")
    if ("`impulse'"=="") != ("`response'"=="") {
        di as err "Specify impulse() and response() together."
        exit 198
    }
    if !`doirf' {
        if "`condition'`percentiles'`at'`scenarios'`bootstrap'`citype'`center'`refit'`biascorrect'`mode'`name'`saving'`drawsaving'`stdshock'`cumulative'`stableonly'`nograph'`vertical'`horizontal'`replace'"!="" | ///
            `blocklength'!=0 | `plotfrom'!=0 | `horizon'!=20 | `reps'!=1000 | `shocksize'!=1 | `level'!=95 | `seed'!=-1 {
            di as err "IRF options require both impulse() and response()."
            exit 198
        }
    }
    else {
        if !`nz' {
            di as err "Conditional IRFs require at least one interact() variable."
            exit 198
        }
        local found_imp 0
        local found_resp 0
        foreach y of local varlist {
            if "`y'"=="`impulse'" local found_imp 1
            if "`y'"=="`response'" local found_resp 1
        }
        if !`found_imp' | !`found_resp' {
            di as err "impulse() and response() must exactly name endogenous variables."
            exit 198
        }
        if missing(`horizon',`reps',`level') | `horizon'<0 | `reps'<0 | `level'<=0 | `level'>=100 {
            di as err "Require horizon() and reps() >= 0 and 0 < level() < 100."
            exit 198
        }
        if !inrange(`plotfrom',0,`horizon') {
            di as err "plotfrom() must be between 0 and horizon()."
            exit 198
        }
        if missing(`shocksize',`seed') | `shocksize'==0 | `seed'<-1 {
            di as err "Require a finite nonzero shock and seed >= -1."
            exit 198
        }
        if "`percentiles'"!="" & "`at'"!="" {
            di as err "percentiles() and at() are mutually exclusive."
            exit 198
        }
        if "`scenarios'"!="" {
            if "`percentiles'"!="" | "`at'"!="" | "`condition'"!="" {
                di as err "scenarios() cannot be combined with percentiles(), at() or condition()."
                exit 198
            }
            confirm matrix `scenarios'
        }
        if "`percentiles'"=="" local percentiles "20 80"
        tokenize `percentiles'
        local qlo `1'
        local qhi `2'
        if `qlo'>`qhi' {
            di as err "percentiles() must be given in low-high order."
            exit 198
        }
        local useat = ("`at'"!="")
        local alo 0
        local ahi 0
        if `useat' {
            tokenize `at'
            local alo `1'
            local ahi `2'
            if missing(`alo',`ahi') | `alo'>`ahi' {
                di as err "at() requires two finite values in low-high order."
                exit 198
            }
        }
        // Resolve legacy spellings before choosing defaults or checking options.
        mata: st_local("bootstrap",ip19_bootname(st_local("bootstrap")))
        if "`bootstrap'"=="" local bootstrap "parametric"
        local ongrid = inlist("`bootstrap'","grid_gaussian","grid_residual")
        if !`ongrid' & !inlist("`bootstrap'","parametric","wild","wildrademacher","residual", ///
            "clusterwild","timewild","blockwild") {
            di as err "Unknown bootstrap() method. See help ipvar."
            exit 198
        }
        if `ongrid' & "`exog'"!="" {
            di as err "bootstrap(`bootstrap') does not support exog(). Use a recursive method instead."
            exit 198
        }
        local citype = lower("`citype'")
        if "`citype'"=="" local citype = cond(`ongrid',"percentile","stata")
        if !inlist("`citype'","stata","percentile","shortest","basic","studentized") {
            di as err "citype(): stata, percentile, shortest, basic or studentized."
            exit 198
        }
        if "`citype'"=="shortest" & abs(10*`level'-round(10*`level'))>1e-8 {
            di as err "shortest requires a confidence level in increments of 0.1."
            exit 198
        }
        local refit = lower("`refit'")
        if "`refit'"=="" local refit "auto"
        if !inlist("`refit'","auto","fe","pooled") {
            di as err "refit(): auto, fe or pooled."
            exit 198
        }
        if "`refit'"=="auto" local refit = cond(`ongrid' | !`usefe',"pooled","fe")
        if "`refit'"=="fe" & !`usefe' {
            di as err "refit(fe) requires an original model with fixed effects."
            exit 198
        }
        local biascorrect = lower("`biascorrect'")
        if "`biascorrect'"=="" local biascorrect "none"
        if !inlist("`biascorrect'","none","spj") {
            di as err "biascorrect(): none or spj."
            exit 198
        }
        if "`biascorrect'"=="spj" & (!`usefe' | "`refit'"!="fe" | `ongrid' | "`stdshock'"!="") {
            di as err "SPJ requires FE, a recursive bootstrap with refit(fe), and a shock in own-impact units (no stdshock)."
            exit 198
        }
        if "`bootstrap'"=="blockwild" {
            if missing(`blocklength') | `blocklength'<1 {
                di as err "Specify blocklength(#) >= 1 in calendar periods for blockwild."
                exit 198
            }
        }
        else if `blocklength'!=0 {
            di as err "blocklength() is only for bootstrap(blockwild)."
            exit 198
        }
        if inlist("`citype'","basic","studentized") & `reps'==0 {
            di as err "basic and studentized intervals require positive reps()."
            exit 198
        }
        if "`citype'"=="studentized" & ("`stdshock'"!="" | `ongrid' | "`biascorrect'"=="spj" | ///
            ("`refit'"=="fe")!=`usefe') {
            di as err "Studentized requires a shock in own-impact units, the original estimator, no SPJ and a recursive bootstrap."
            exit 198
        }
        local center = lower("`center'")
        if "`center'"=="" local center = cond(inlist("`citype'","basic","studentized"),"original","mean")
        if !inlist("`center'","mean","median","original") {
            di as err "center(): mean, median or original."
            exit 198
        }
        if `reps'==0 local center "original"
        if `reps'==0 & "`drawsaving'"!="" {
            di as err "drawsaving() requires positive reps()."
            exit 198
        }
        local mode = lower("`mode'")
        if "`mode'"=="" local mode "overlay"
        if !inlist("`mode'","overlay","separate","difference") {
            di as err "mode(): overlay, separate or difference."
            exit 198
        }
        if "`vertical'"!="" & "`horizontal'"!="" {
            di as err "Specify vertical or horizontal, not both."
            exit 198
        }
        if "`name'"=="" local name "ipvar_irf"
        local path1 = subinstr("`saving'",char(92),"/",.)
        local path2 = subinstr("`drawsaving'",char(92),"/",.)
        foreach k in 1 2 {
            if c(os)=="Windows" local path`k' = lower("`path`k''")
            if substr("`path`k''",1,2)=="./" local path`k' = substr("`path`k''",3,.)
            if !regexm("`path`k''","[.][^/]+$") local path`k' "`path`k''.dta"
        }
        if "`saving'"!="" & "`drawsaving'"!="" & "`path1'"=="`path2'" {
            di as err "saving() and drawsaving() must name different files."
            exit 198
        }
        if "`replace'"=="" {
            if "`saving'"!="" confirm new file "`saving'"
            if "`drawsaving'"!="" confirm new file "`drawsaving'"
        }
        if `seed'>=0 quietly set seed `seed'
        local std = ("`stdshock'"!="")
        local cum = ("`cumulative'"!="")
        local stable = ("`stableonly'"!="")
    }

    marksample scope, novarlist
    marksample touse
    quietly xtset
    local step = r(tdelta)
    local id "`r(panelvar)'"
    local tv "`r(timevar)'"
    if "`id'" == "" | "`tv'" == "" {
        di as err "Declare both panel and time variables with xtset."
        exit 459
    }
    quietly markout `scope' `id' `tv'
    quietly sort `id' `tv'

    tempvar obs lagobs
    quietly gen double `obs' = _n
    quietly gen double `lagobs' = L.`obs'
    local lagvars
    forvalues l = 1/`lags' {
        foreach y of local varlist {
            tempvar yy
            quietly gen double `yy' = L`l'.`y'
            local lagvars `lagvars' `yy'
        }
    }
    local zvars
    foreach z of local interact {
        tempvar zz
        quietly gen double `zz' = `z'
        local zvars `zvars' `zz'
    }
    local xvars
    foreach x of local exog {
        tempvar xx
        quietly gen double `xx' = `x'
        local xvars `xvars' `xx'
    }
    quietly markout `touse' `id' `tv' `lagvars' `zvars' `xvars'
    quietly count if `touse'
    if r(N)==0 {
        di as err "No complete observations after constructing panel lags."
        exit 2000
    }

    tempname R b V B S df
    if "`restrict'" != "" {
        capture confirm matrix `restrict'
        if _rc {
            di as err "restrict() must name an existing 0/1 matrix."
            exit 198
        }
        matrix `R' = `restrict'
    }
    else matrix `R' = J(`q',`q'*(1+`nz'),0)
    if rowsof(`R') != `q' | colsof(`R') != `q'*(1+`nz') {
        di as err "restrict() must be q by q*(1+number of interaction variables)."
        exit 503
    }

    // The Mata definitions below are compiled when Stata loads this file.
    capture mata: st_local("ip19_engine_loaded_ver",strtrim(strofreal(ip19_engine_version())))
    if _rc | "`ip19_engine_loaded_ver'"!="5" {
        di as err "The IPVAR functions are unavailable. Reload ipvar in a fresh Stata session."
        exit 498
    }

    // Identify this model snapshot for the IRF stage of this same command.
    local token "`c(current_date)'_`c(current_time)'_`b'"
    mata: ip19_fit_stata("`varlist'", "`lagvars'", "`zvars'", "`xvars'", ///
        "`id'", "`obs'", "`lagobs'", "`touse'", "`interact'", "`exog'", ///
        `lags', `usefe', `zcontrolflag', `hominterc', "`R'", "`token'", ///
        "`b'", "`V'", "`B'", "`S'", "`df'")
    if "`ip19_ok'" != "1" {
        di as err "`ip19_msg'"
        exit 498
    }

    // ereturn post consumes the variable passed in esample(). The calendar
    // grid builder still needs touse to locate the original usable dates.
    // Post a separate copy; the working sample survives until this ado exits.
    tempvar esample_post
    quietly gen byte `esample_post' = `touse'
    ereturn post `b' `V', esample(`esample_post') obs(`ip19_N')
    ereturn local cmd "ipvar"
    ereturn local ipvar_version "0.4.3"
    ereturn local cmdline `"`origcmd'"'
    ereturn local ip19_token "`token'"
    ereturn local depvars "`varlist'"
    ereturn local interact "`interact'"
    ereturn local exog "`exog'"
    ereturn local panelvar "`id'"
    ereturn local timevar "`tv'"
    ereturn local vce "ols"
    ereturn local vcetype "Conventional OLS"
    ereturn scalar lags = `lags'
    ereturn scalar N_g = `ip19_G'
    ereturn scalar Ti_min = `ip19_tmin'
    ereturn scalar Ti_med = `ip19_tmed'
    ereturn scalar Ti_max = `ip19_tmax'
    ereturn scalar singletons = `ip19_single'
    ereturn scalar segments = `ip19_runs'
    ereturn scalar fe = `usefe'
    ereturn scalar zcontrol = `zcontrolflag'
    ereturn scalar hominterc = `hominterc'
    ereturn scalar n_interact = `nz'
    ereturn scalar omitted_controls = `ip19_absorbed'
    ereturn matrix B_struct = `B'
    ereturn matrix Sigma = `S'
    ereturn matrix df_eq = `df'
    ereturn matrix restrictions = `R'

    _ipvar19_results `nodisplay'
    ereturn scalar has_irf = 0
    if !`doirf' {
        di as txt "Add impulse() and response() to compute conditional IRFs in the same command."
        exit
    }

    tempname T P IRFmean SC RAW BT SE
    mata: ip19_irf_stata("`token'", "`impulse'", "`response'", ///
        "`condition'", `qlo', `qhi', `useat', `alo', `ahi', "`scenarios'", ///
        `horizon', `shocksize', `std', `cum', "`bootstrap'", `reps', ///
        `level', "`center'", `stable', "`T'", "`P'", "`IRFmean'", "`SC'", "`RAW'", "`BT'", "`SE'")
    if "`ip19_ok'"!="1" {
        di as err "`ip19_msg'"
        exit 498
    }

    matrix colnames `T' = horizon low low_lb low_ub high high_lb high_ub difference diff_lb diff_ub
    matrix colnames `P' = low high difference
    matrix colnames `IRFmean' = low high difference
    matrix rownames `SC' = low high
    local zcols
    forvalues j = 1/`nz' {
        local zcols `zcols' z`j'
    }
    matrix colnames `SC' = `zcols'
    matrix colnames `RAW' = low high difference
    matrix colnames `SE' = low high difference

    // Keep T alive for svmat in the graph/export frame; ereturn otherwise moves it.
    ereturn matrix irf_table = `T', copy
    ereturn matrix irf_original = `P'
    ereturn matrix irf_uncorrected = `RAW'
    ereturn matrix B_irf = `BT'
    ereturn matrix irf_se = `SE'
    ereturn matrix irf_bootstrap_mean = `IRFmean'
    ereturn matrix irf_scenarios = `SC'
    ereturn scalar has_irf = 1
    ereturn scalar irf_plotfrom = `plotfrom'
    ereturn scalar irf_reps = `reps'
    ereturn scalar irf_excluded = `reps' - `ip19_success'
    local scsource "percentiles"
    if `useat' local scsource "at"
    if "`scenarios'"!="" local scsource "scenarios"
    ereturn local irf_scenario_source "`scsource'"
    ereturn scalar irf_valid = `ip19_success'
    ereturn scalar irf_failed = `ip19_failed'
    ereturn scalar irf_unstable = `ip19_unstable'
    ereturn scalar irf_student_failed = `ip19_studentfailed'
    ereturn scalar irf_blocklength = `blocklength'
    ereturn scalar irf_rho_low = `ip19_rholo'
    ereturn scalar irf_rho_high = `ip19_rhohi'
    ereturn scalar irf_level = `level'
    ereturn scalar irf_horizon = `horizon'
    ereturn scalar irf_shocksize = `shocksize'
    ereturn scalar irf_cumulative = `cum'
    ereturn scalar irf_stdshock = `std'
    ereturn scalar irf_stableonly = `stable'
    ereturn scalar irf_seed = `seed'
    ereturn local irf_impulse "`impulse'"
    ereturn local irf_response "`response'"
    if "`scenarios'"!="" ereturn local irf_condition "explicit scenarios"
    else ereturn local irf_condition "`ip19_zlabel'"
    ereturn local irf_bootstrap "`bootstrap'"
    ereturn local irf_citype "`citype'"
    ereturn scalar irf_refit_mismatch = (("`refit'"=="fe")!=`usefe')
    ereturn local irf_refit "`refit'"
    ereturn local irf_biascorrect "`biascorrect'"
    if "`citype'"=="studentized" {
        local svce "HC0"
        if "`bootstrap'"=="clusterwild" local svce "panel CR0"
        if "`bootstrap'"=="timewild" local svce "calendar CR0"
        if "`bootstrap'"=="blockwild" local svce "calendar Bartlett HAC0"
        ereturn local irf_student_vce "`svce'"
    }
    ereturn local irf_center "`center'"
    _ipvar19_irfresults

    if "`drawsaving'"!="" {
        tempname dfout
        frame create `dfout'
        frame `dfout': mata: ip19_export_draws()
        if "`replace'"!="" frame `dfout': quietly save "`drawsaving'", replace
        else frame `dfout': quietly save "`drawsaving'"
        frame drop `dfout'
    }
    if "`saving'"!="" | "`nograph'"=="" {
        tempname resultsframe
        frame create `resultsframe'
        frame `resultsframe': quietly svmat double `T', names(col)
        frame `resultsframe': label variable horizon "Horizon"
        frame `resultsframe': label variable difference "High minus low"
        if "`saving'"!="" {
            if "`replace'"!="" frame `resultsframe': quietly save "`saving'", replace
            else frame `resultsframe': quietly save "`saving'"
        }
        if "`nograph'"=="" {
            // Restrict only the plotting frame, after saving the full table.
            if `plotfrom'>0 {
                frame `resultsframe': quietly keep if horizon>=`plotfrom'
            }
            local ylabel "Impulse response"
            if `cum' local ylabel "Cumulative response"
            local lotext "Low (P`qlo')"
            local hitext "High (P`qhi')"
            if `useat' {
                local lotext "Low (`alo')"
                local hitext "High (`ahi')"
            }
            if "`scenarios'"!="" {
                local lotext "Scenario 1"
                local hitext "Scenario 2"
            }
            // Use opaque, pre-mixed RGB fills. Do not rely on alpha blending or
            // a color(none) outline: some graph display/export paths lose the fill.
            // Draw both empirical limits on top so they remain visible in overlaps.
            local ciplot1
            local ciplot2
            local ciplotd
            local cibounds1
            local cibounds2
            local ciboundsd
            local legorder `"order(1 "`hitext'" 2 "`lotext'")"'
            if `reps'>0 {
                local ciplot1 `"(rarea high_ub high_lb horizon, sort color("156 188 230") fcolor("156 188 230") lcolor("156 188 230") fintensity(100) lwidth(vthin))"'
                local ciplot2 `"(rarea low_ub low_lb horizon, sort color("242 167 177") fcolor("242 167 177") lcolor("242 167 177") fintensity(100) lwidth(vthin))"'
                local ciplotd `"(rarea diff_ub diff_lb horizon, sort color("149 204 171") fcolor("149 204 171") lcolor("149 204 171") fintensity(100) lwidth(vthin))"'
                local cibounds1 (rline high_ub high_lb horizon, sort lcolor(navy) lpattern(dot) lwidth(medthin))
                local cibounds2 (rline low_ub low_lb horizon, sort lcolor(maroon) lpattern(dot) lwidth(medthin))
                local ciboundsd (rline diff_ub diff_lb horizon, sort lcolor(forest_green) lpattern(dot) lwidth(medthin))
                local legorder `"order(5 "`hitext'" 6 "`lotext'")"'
            }
            local seriesplot "line"
            local highstyle "lcolor(navy) lwidth(medthick)"
            local lowstyle "lcolor(maroon) lpattern(dash) lwidth(medthick)"
            local diffstyle "lcolor(forest_green) lwidth(medthick)"
            if `plotfrom'==`horizon' {
                local seriesplot "scatter"
                local highstyle "mcolor(navy) msymbol(O)"
                local lowstyle "mcolor(maroon) msymbol(Th)"
                local diffstyle "mcolor(forest_green) msymbol(O)"
                if `reps'>0 {
                    local ciplot1 (rcap high_ub high_lb horizon, lcolor(navy))
                    local ciplot2 (rcap low_ub low_lb horizon, lcolor(maroon))
                    local ciplotd (rcap diff_ub diff_lb horizon, lcolor(forest_green))
                    local cibounds1
                    local cibounds2
                    local ciboundsd
                    local legorder `"order(3 "`hitext'" 4 "`lotext'")"'
                }
            }
            tempname g1 g2 g3
            local lowseparate "lcolor(maroon) lwidth(medthick)"
            if `plotfrom'==`horizon' local lowseparate "`lowstyle'"
            // Compact publication typography, with smaller panel titles.
            local axticks "xlabel(, labsize(small)) ylabel(, labsize(small))"
            if "`mode'"=="overlay" {
                frame `resultsframe': quietly twoway `ciplot1' `ciplot2' `cibounds1' `cibounds2' ///
                    (`seriesplot' high horizon, `highstyle') ///
                    (`seriesplot' low horizon, `lowstyle'), ///
                    yline(0, lcolor(gs10) lpattern(shortdash)) ///
                    xtitle("Horizon", size(vsmall)) ytitle("`ylabel'", size(vsmall)) `axticks' ///
                    title("Conditional IRFs", size(small)) ///
                    legend(`legorder' position(6) ring(4) rows(1) size(tiny) region(lstyle(none))) ///
                    scheme(stcolor) graphregion(color(white)) name(`g1', replace) nodraw
            }
            if "`mode'"=="separate" {
                frame `resultsframe': quietly twoway `ciplot1' `cibounds1' (`seriesplot' high horizon, `highstyle'), ///
                    yline(0, lcolor(gs10) lpattern(shortdash)) legend(off) ///
                    xtitle("Horizon", size(vsmall)) ytitle("`ylabel'", size(vsmall)) `axticks' ///
                    title("`hitext'", size(small)) ///
                    scheme(stcolor) graphregion(color(white)) name(`g1', replace) nodraw
                frame `resultsframe': quietly twoway `ciplot2' `cibounds2' (`seriesplot' low horizon, `lowseparate'), ///
                    yline(0, lcolor(gs10) lpattern(shortdash)) legend(off) ///
                    xtitle("Horizon", size(vsmall)) ytitle("`ylabel'", size(vsmall)) `axticks' ///
                    title("`lotext'", size(small)) ///
                    scheme(stcolor) graphregion(color(white)) name(`g3', replace) nodraw
            }
            frame `resultsframe': quietly twoway `ciplotd' `ciboundsd' (`seriesplot' difference horizon, `diffstyle'), ///
                yline(0, lcolor(gs10) lpattern(shortdash)) ///
                xtitle("Horizon", size(vsmall)) ytitle("High minus low", size(vsmall)) `axticks' ///
                title("Difference of IRFs", size(small)) ///
                legend(off) scheme(stcolor) graphregion(color(white)) name(`g2', replace) nodraw
            // Publication layout: stacked panels by default, with a portrait aspect ratio.
            local layout "cols(1) xsize(7) ysize(8.6) iscale(.95)"
            if "`mode'"=="separate" local layout "cols(1) xsize(7) ysize(10.5) iscale(.85)"
            if "`horizontal'"!="" {
                local layout "cols(2) xsize(10) ysize(5.2) iscale(.85)"
                if "`mode'"=="separate" local layout "cols(3) xsize(12) ysize(4.8) iscale(.8)"
            }
            if "`mode'"=="overlay" {
                graph combine `g1' `g2', `layout' xcommon ///
                    scheme(stcolor) graphregion(color(white)) name(`name', replace)
                graph drop `g1' `g2'
            }
            else if "`mode'"=="separate" {
                graph combine `g1' `g3' `g2', `layout' xcommon ///
                    scheme(stcolor) graphregion(color(white)) name(`name', replace)
                graph drop `g1' `g3' `g2'
            }
            else {
                graph combine `g2', cols(1) xsize(7) ysize(4.4) iscale(1) ///
                    scheme(stcolor) graphregion(color(white)) name(`name', replace)
                graph drop `g2'
            }
        }
        frame drop `resultsframe'
    }
end

// Read-only displays. They also work after estimates restore without
// retrieving the last model held in Mata, rebuilding variables or refitting.
program define _ipvar19_results
    version 19.0
    args hide
    di _n as txt "Interacted panel VAR (recursive OLS)"
    di as txt "Observations " as res %10.0fc e(N) ///
        as txt "   Panels " as res %7.0fc e(N_g) ///
        as txt "   Lags " as res e(lags) ///
        as txt "   Panel fixed effects " as res cond(e(fe),"yes","no")
    di as txt "Periods per panel (min / median / max)  " ///
        as res e(Ti_min) " / " e(Ti_med) " / " e(Ti_max) ///
        as txt "   Segments " as res e(segments)
    if e(singletons)>0 di as txt "Warning: " e(singletons) " panel(s) with one usable row."
    if e(omitted_controls)>0 di as txt ///
        "Note: " e(omitted_controls) " equation-specific zero-variation control(s) absorbed."
    if "`hide'"!="" exit
    if !c(noisily) {
        ereturn display
        exit
    }

    // Stata computes b, se, z, p, ll and ul exactly as before. Keep e(b),
    // e(V) and the original r(table) names intact for postestimation.
    if "`c(coeftabresults)'"=="off" {
        nobreak {
            set coeftabresults on
            capture quietly ereturn display
            local rc = _rc
            set coeftabresults off
        }
        if `rc' exit `rc'
    }
    else quietly ereturn display
    local ip19_printed 0
    mata: ip19_show_coef()
    if !`ip19_printed' ereturn display
end

program define _ipvar19_irfresults
    version 19.0
    if !c(noisily) exit
    local what "Impulse response"
    if e(irf_cumulative) local what "Cumulative impulse response"
    di _n as txt "`what' of " as res "`e(irf_response)'" ///
        as txt " to a shock in " as res "`e(irf_impulse)'"
    if "`e(irf_scenario_source)'"!="scenarios" ///
        di as txt "Conditioning variable   " as res "`e(irf_condition)'"
    mata: ip19_show_scenarios()
    if "`e(irf_biascorrect)'"=="spj" {
        di as txt "Split-panel jackknife for IRFs. Corrected coefficients are stored in e(B_irf)."
        di as txt "e(b), e(V), e(B_struct) and e(Sigma) retain the full-sample OLS estimates."
    }
    if e(irf_reps)==0 {
        di as txt "IRF point estimates only. No bootstrap requested (reps(0))."
        exit
    }
    // Older saved estimates may still contain the original spelling.
    // Normalize only the displayed label on replay, leaving e() intact.
    mata: st_local("method",ip19_bootname(st_global("e(irf_bootstrap)")))
    di as txt "Bootstrap   " as res "`method'" ///
        as txt "    Refit   " as res "`e(irf_refit)'" ///
        as txt "    IRF intervals   " as res e(irf_level) "% `e(irf_citype)'"
    di as txt "Valid draws   " as res e(irf_valid) " / " e(irf_reps) ///
        as txt "    Failed   " as res e(irf_failed) ///
        as txt "    Unstable   " as res e(irf_unstable)
    if e(irf_stableonly) di as txt "Note: unstable attempts excluded by stableonly."
    if e(irf_valid)<e(irf_reps) di as txt ///
        "Warning: intervals use only valid paired draws. Inspect attrition."
    if e(irf_valid)<100 di as txt ///
        "Warning: fewer than 100 valid draws. Tail estimates may be imprecise."
    if e(irf_refit_mismatch) di as txt ///
        "Original estimator = panel fixed effects. Bootstrap estimator = pooled OLS."
    if "`e(irf_citype)'"=="studentized" ///
        di as txt "Bootstrap-t delta SE = `e(irf_student_vce)'. Studentization failures = " as res e(irf_student_failed)
    if "`method'"=="grid_gaussian" ///
        di as txt "Common time grid with resampled Gaussian innovation vectors."
    if "`method'"=="grid_residual" ///
        di as txt "Common time grid with resampled vectors of fitted residuals."
    if "`e(irf_bootstrap)'"=="clusterwild" & e(N_g)<30 ///
        di as txt "Warning: few panel clusters. Inference may be unreliable."
    if "`e(irf_bootstrap)'"=="blockwild" di as txt "Calendar block length: " e(irf_blocklength) "."
    if inlist("`e(irf_citype)'","basic","studentized") & "`e(irf_center)'"!="original" ///
        di as txt "Intervals target the original estimate. center() controls the displayed curves."
end

version 19.0
// IPVAR 0.4.3. Embedded Mata implementation.
// Coefficient convention: structural RHS contemporaneous C, J = I - C.
// For each current/lagged endogenous variable, the design block is [y, y*z1, ...].
mata:

struct ip19_fit {
    real scalar ok, absorbed
    string scalar message
    real matrix B, E, alpha, V
    real rowvector sig, df, b
    string matrix stripe
}
struct ip19_model {
    real scalar p, q, m, fe, n, G, zcontrol, hominterc
    real matrix Y, L, Z, W, R, panels
    real colvector id, start, time
    string rowvector ynames, znames, wnames, dnames
    string scalar token
    struct ip19_fit scalar F
}
struct ip19_curves {
    real scalar ok, rho
    real colvector irf
}

real scalar ip19_engine_version()
{
    return(5)
}

// Canonical public bootstrap names for estimation and replay.
string scalar ip19_bootname(string scalar raw)
{
    string scalar method
    method=strlower(strtrim(raw))
    if(method=="towbin") return("grid_gaussian")
    if(method=="towbinresidual") return("grid_residual")
    return(method)
}

real matrix ip19_expand(real matrix Y, real matrix Z)
{
    real scalar j, k, m
    real matrix X
    m=cols(Z)
    X=J(rows(Y),cols(Y)*(m+1),0)
    for (j=1;j<=cols(Y);j++) {
        X[.,(j-1)*(m+1)+1]=Y[.,j]
        for (k=1;k<=m;k++) X[.,(j-1)*(m+1)+1+k]=Y[.,j]:*Z[.,k]
    }
    return(X)
}

real matrix ip19_within(real matrix X, real matrix panels)
{
    real scalar g, a, b
    real matrix D, H
    D=X
    if (cols(X)==0) return(D)
    for (g=1;g<=rows(panels);g++) {
        a=panels[g,1]; b=panels[g,2]
        H=X[|a,1\b,cols(X)|]
        D[|a,1\b,cols(X)|]=H:-mean(H)
    }
    return(D)
}

string rowvector ip19_names(real scalar q, real scalar m, real scalar p, string rowvector Wnames)
{
    string rowvector s
    string scalar a
    real scalar l,j,k
    s=J(1,0,"")
    for(l=0;l<=p;l++) {
        for(j=1;j<=q;j++) {
            if(l==0) a="C"+strofreal(j)
            else a="L"+strofreal(l)+"_y"+strofreal(j)
            s=(s,a)
            for(k=1;k<=m;k++) s=(s,a+"_z"+strofreal(k))
        }
    }
    return((s,Wnames))
}

// Free columns: same restrictions and control absorption in every fit.
real rowvector ip19_active(struct ip19_model scalar M,real matrix X,real matrix D,
                          real scalar eq,real scalar absorbed)
{
    real scalar j,k,v,d,dyn,normraw
    real rowvector active
    d=cols(X); dyn=M.q*(M.p+1)*(M.m+1)
        active=J(1,d,0)
        for(j=1;j<=M.q*(M.p+1);j++) {
            if(j<=M.q & j>=eq) continue
            v=mod(j-1,M.q)
            for(k=1;k<=M.m+1;k++) {
                if(M.R[eq,v*(M.m+1)+k]==0) active[(j-1)*(M.m+1)+k]=1
            }
        }
        for(j=dyn+1;j<=d;j++) {
            // Optional level-effect exclusion in the first hominterc equations.
            if(M.zcontrol & eq<=M.hominterc & j<=dyn+M.m) continue
            active[j]=1
            // Absorb exactly/nearly constant controls within panels; never silently
            // drop a structural slope, which could invalidate conditional evaluation.
            if(M.fe) {
                normraw=sqrt(sum(X[.,j]:^2))
                if(sqrt(sum(D[.,j]:^2))<=1e-12*max((normraw,1e-100))) {
                    active[j]=0
                    absorbed=absorbed+1
                }
            }
        }
        return(select(1..d,active))
}

struct ip19_fit scalar ip19_estimate(struct ip19_model scalar M, real matrix Y,
                                     real matrix L, real scalar post)
{
    struct ip19_fit scalar F
    real scalar eq,j,k,d,dyn,v,rnk,df,normraw,pos,ng,newpos,crank,g,a,b,absorbed
    real rowvector active, idx, sc
    real colvector bb, e
    real matrix X,D,DY,Xj,Xs,G,Vj,Vold,Araw
    F.ok=0; F.absorbed=0; F.message=""
    X=(ip19_expand((Y,L),M.Z),M.W)
    dyn=M.q*(M.p+1)*(M.m+1); d=cols(X)
    if (M.fe) {
        D=ip19_within(X,M.panels)
        DY=ip19_within(Y,M.panels)
        ng=M.G
    }
    else {
        D=X
        DY=Y
        ng=0
    }
    F.B=J(d,M.q,0); F.E=J(M.n,M.q,.)
    F.alpha=J(M.n,M.q,0)
    F.sig=J(1,M.q,.); F.df=J(1,M.q,.)
    F.b=J(1,0,.); F.V=J(0,0,.); F.stripe=J(0,2,"")
    for(eq=1;eq<=M.q;eq++) {
        absorbed=F.absorbed
        idx=ip19_active(M,X,D,eq,absorbed)
        F.absorbed=absorbed
        if(cols(idx)==0) {
            F.message="Equation "+strofreal(eq)+": no free regressors."
            return(F)
        }
        df=M.n-ng-cols(idx)
        if(df<=0) {
            F.message="Equation "+strofreal(eq)+": insufficient residual degrees of freedom."
            return(F)
        }
        Xj=D[.,idx]
        sc=sqrt(colsum(Xj:^2))
        if (min(sc)<=0 | hasmissing(sc)) {
            F.message="Equation "+strofreal(eq)+": zero-variation structural regressor; impose a restriction."
            return(F)
        }
        Xs=Xj:/sc
        bb=qrsolve(Xs,DY[.,eq],rnk)
        if(rnk!=cols(idx) | hasmissing(bb)) {
            F.message="Equation "+strofreal(eq)+": collinear design; revise interactions or restrictions."
            return(F)
        }
        bb=bb:/sc'
        F.B[idx',eq]=bb
        e=DY[.,eq]-Xj*bb
        F.E[.,eq]=e
        F.df[eq]=df
        F.sig[eq]=sum(e:^2)/df
        if(hasmissing(F.sig[eq]) | F.sig[eq]<=0) {
            F.message="Equation "+strofreal(eq)+": invalid residual variance."
            return(F)
        }
        if(post) {
            G=quadcross(Xs,Xs)
            Vj=qrinv(G,crank)
            if(crank!=cols(idx) | hasmissing(Vj)) {
                F.message="Equation "+strofreal(eq)+": ill-conditioned coefficient covariance."
                return(F)
            }
            Vj=F.sig[eq]*(Vj:/(sc'*sc))
            Vj=(Vj+Vj')/2
            pos=cols(F.b); newpos=pos+cols(idx)
            Vold=J(newpos,newpos,0)
            if(pos>0) Vold[|1,1\pos,pos|]=F.V
            Vold[|pos+1,pos+1\newpos,newpos|]=Vj
            F.V=Vold
            F.b=(F.b,bb')
            F.stripe=(F.stripe\(J(cols(idx),1,M.ynames[eq]),M.dnames[idx]'))
        }
    }
    if(M.fe) {
        Araw=Y-X*F.B
        for(g=1;g<=M.G;g++) {
            a=M.panels[g,1]; b=M.panels[g,2]
            F.alpha[|a,1\b,M.q|]=J(b-a+1,1,1)*mean(Araw[|a,1\b,M.q|])
        }
    }
    F.ok=1
    return(F)
}

void ip19_fit_stata(string scalar yn, string scalar ln, string scalar zn, string scalar xn,
                   string scalar idn, string scalar obsname, string scalar lagobs,
                   string scalar use, string scalar zlabels, string scalar xlabels,
                   real scalar p, real scalar fe, real scalar zcontrol, real scalar hominterc,
                   string scalar Rname, string scalar token,
                   string scalar bname, string scalar Vname, string scalar Bname,
                   string scalar Sname, string scalar dfname)
{
    external struct ip19_model scalar IP19_MODEL
    struct ip19_model scalar M
    real colvector obs, prev, ti, dates
    real scalar i
    st_local("ip19_ok","0"); st_local("ip19_msg","IPVAR estimation failed.")
    M.Y=st_data(.,tokens(yn),use); M.L=st_data(.,tokens(ln),use)
    M.n=rows(M.Y); M.q=cols(M.Y); M.p=p; M.fe=fe; M.zcontrol=zcontrol; M.hominterc=hominterc
    M.id=st_data(.,idn,use)
    dates=st_data(.,st_local("tv"),use)
    M.time=round((dates:-min(dates)):/strtoreal(st_local("step")),1):+1
    M.panels=panelsetup(M.id,1)
    M.G=rows(M.panels)
    M.Z=J(M.n,0,.)
    if(strlen(strtrim(zn))) M.Z=st_data(.,tokens(zn),use)
    M.m=cols(M.Z)
    M.ynames=tokens(yn); M.znames=tokens(zlabels)
    M.W=J(M.n,0,.); M.wnames=J(1,0,"")
    if(zcontrol) {
        M.W=M.Z
        for(i=1;i<=M.m;i++) M.wnames=(M.wnames,"z"+strofreal(i)+"_level")
    }
    if(strlen(strtrim(xn))) {
        M.W=(M.W,st_data(.,tokens(xn),use))
        for(i=1;i<=cols(tokens(xn));i++) M.wnames=(M.wnames,"x"+strofreal(i))
    }
    if(!fe) {
        M.W=(M.W,J(M.n,1,1))
        M.wnames=(M.wnames,"_cons")
    }
    M.dnames=ip19_names(M.q,M.m,p,M.wnames)
    M.R=st_matrix(Rname)
    if(sum((M.R:!=0):&(M.R:!=1))) {
        st_local("ip19_msg","restrict() must contain only 0 and 1.")
        return
    }
    obs=st_data(.,obsname,use); prev=st_data(.,lagobs,use)
    // Each run of consecutive usable dates is simulated conditionally on observed
    // presample lags. A gap or if/in exclusion starts a fresh run.
    M.start=J(M.n,1,1)
    for(i=2;i<=M.n;i++) {
        if(prev[i]==obs[i-1] & M.id[i]==M.id[i-1]) M.start[i]=M.start[i-1]
        else M.start[i]=i
    }
    ti=sort(M.panels[.,2]-M.panels[.,1]:+1,1)
    st_local("ip19_tmin",strofreal(min(ti)))
    st_local("ip19_tmed",strofreal((ti[ceil(M.G/2)]+ti[floor(M.G/2)+1])/2))
    st_local("ip19_tmax",strofreal(max(ti)))
    st_local("ip19_single",strofreal(sum(ti:==1)))
    st_local("ip19_runs",strofreal(sum(M.start:==(1::M.n))))
    M.F=ip19_estimate(M,M.Y,M.L,1)
    if(!M.F.ok) {
        st_local("ip19_msg",M.F.message)
        return
    }
    M.token=token
    st_matrix(bname,M.F.b); st_matrixcolstripe(bname,M.F.stripe)
    st_matrix(Vname,M.F.V); st_matrixrowstripe(Vname,M.F.stripe)
    st_matrixcolstripe(Vname,M.F.stripe)
    st_matrix(Bname,M.F.B)
    st_matrixrowstripe(Bname,(J(cols(M.dnames),1,""),M.dnames'))
    st_matrixcolstripe(Bname,(J(M.q,1,""),M.ynames'))
    st_matrix(Sname,diag(M.F.sig))
    st_matrixrowstripe(Sname,(J(M.q,1,""),M.ynames'))
    st_matrixcolstripe(Sname,(J(M.q,1,""),M.ynames'))
    st_matrix(dfname,M.F.df)
    st_matrixcolstripe(dfname,(J(M.q,1,""),M.ynames'))
    IP19_MODEL=M
    st_local("ip19_N",strofreal(M.n))
    st_local("ip19_G",strofreal(M.G))
    st_local("ip19_absorbed",strofreal(M.F.absorbed))
    st_local("ip19_ok","1")
}

real scalar ip19_pct(real colvector x, real scalar p)
{
    real scalar n,k,a
    real colvector sorted
    sorted=sort(x,1); n=rows(sorted)
    if(n==0) return(.)
    if(p<=0) return(sorted[1])
    if(p>=100) return(sorted[n])
    a=n*p/100; k=ceil(a)
    if(abs(a-round(a,1))<1e-10 & round(a,1)>=1 & round(a,1)<n) {
        k=round(a,1)
        return((sorted[k]+sorted[k+1])/2)
    }
    return(sorted[k])
}

// Structural contemporaneous and lag matrices evaluated at one frozen z.
real matrix ip19_condcoef(struct ip19_model scalar M, real matrix B, real rowvector z)
{
    real scalar j, n
    real matrix C
    real rowvector a
    a=(1,z); n=M.q*(M.p+1)
    C=J(M.q,n,0)
    for(j=1;j<=n;j++) C[.,j]=(a*B[|(j-1)*(M.m+1)+1,1\j*(M.m+1),M.q|])'
    return(C)
}

struct ip19_curves scalar ip19_irf(struct ip19_model scalar M, struct ip19_fit scalar F,
        real rowvector z, real scalar shock, real scalar resp, real scalar horizon,
        real scalar size, real scalar stdshock, real scalar cumulative)
{
    struct ip19_curves scalar O
    real matrix C,A0,AR,K,P
    real colvector s, e
    real scalar h
    O.ok=0; O.rho=.; O.irf=J(horizon+1,1,.)
    C=ip19_condcoef(M,F.B,z)
    A0=I(M.q)-C[.,1..M.q]
    AR=lusolve(A0,C[.,(M.q+1)..cols(C)])
    if(hasmissing(AR)) return(O)
    P=lusolve(A0,diag(sqrt(F.sig)))
    if(hasmissing(P) | P[shock,shock]==0) return(O)
    e=P[.,shock]*size
    if(!stdshock) e=e/P[shock,shock]
    K=AR
    if(M.p>1) K=(K\(I(M.q*(M.p-1)),J(M.q*(M.p-1),M.q,0)))
    O.rho=max(abs(eigenvalues(K)))
    if(hasmissing(O.rho)) return(O)
    s=e
    if(M.p>1) s=(s\J(M.q*(M.p-1),1,0))
    O.irf[1]=s[resp]
    for(h=1;h<=horizon;h++) {
        s=K*s
        O.irf[h+1]=s[resp]
        if(cumulative) O.irf[h+1]=O.irf[h]+O.irf[h+1]
    }
    if(hasmissing(O.irf)) return(O)
    O.ok=1
    return(O)
}

// Draw y* recursively. Conditions and exogenous paths are fixed; each contiguous
// estimation segment gets its actual presample lag history. Re-estimation uses
// the same fixed effects treatment, restrictions and rows as the original.
// Calendar-time MA multipliers. Bartlett covariance at lag k: max(1-|k|/bl,0).
// The same multiplier is used across equations and (for time methods) panels.
real colvector ip19_depend_weights(struct ip19_model scalar M,string scalar method,real scalar bl)
{
    real colvector w,eta,u
    real scalar g,a,b,H,j
    if(method=="clusterwild") {
        eta=rnormal(M.G,1,0,1)
        w=J(M.n,1,.)
        for(g=1;g<=M.G;g++) {
            a=M.panels[g,1]; b=M.panels[g,2]
            w[a..b]=J(b-a+1,1,eta[g])
        }
        return(w)
    }
    H=max(M.time)
    if(method=="timewild") bl=1
    eta=rnormal(H+bl-1,1,0,1)
    u=J(H,1,0)
    for(j=1;j<=bl;j++) u=u+eta[j..(j+H-1)]
    return(u[M.time]:/sqrt(bl))
}

real matrix ip19_innovations(struct ip19_model scalar M,string scalar method,real scalar bl)
{
    real matrix U,Ec
    real colvector w
    if(method=="parametric") U=rnormal(M.n,M.q,0,1):*sqrt(M.F.sig)
    else if(method=="residual") {
        Ec=M.F.E:-mean(M.F.E)
        w=floor(runiform(M.n,1)*M.n):+1
        U=Ec[w,.]
    }
    else if(method=="clusterwild" | method=="timewild" | method=="blockwild") {
        w=ip19_depend_weights(M,method,bl)
        U=M.F.E:*w
    }
    else {
        if(method=="wildrademacher") w=2*(runiform(M.n,1):>=.5):-1
        else w=rnormal(M.n,1,0,1)
        // Same scalar multiplier across structural equations at each observation.
        U=M.F.E:*w
    }
    return(U)
}

void ip19_recursive_path(struct ip19_model scalar M,real matrix U,
                        real matrix Ystar,real matrix Lstar)
{
    real matrix mu,v
    real rowvector allrow,x
    real scalar t,j,l,ind
    mu=M.F.alpha
    if(cols(M.W)>0) mu=mu+M.W*M.F.B[|(M.q*(M.p+1)*(M.m+1)+1),1\rows(M.F.B),M.q|]
    Ystar=J(M.n,M.q,.); Lstar=M.L
    for(t=1;t<=M.n;t++) {
        for(l=1;l<=M.p;l++) {
            if(t-l>=M.start[t]) Lstar[t,((l-1)*M.q+1)..(l*M.q)]=Ystar[t-l,.]
        }
        allrow=(J(1,M.q,0),Lstar[t,.])
        x=ip19_expand(allrow,M.Z[t,.])
        for(j=1;j<=M.q;j++) {
            v=x*M.F.B[|1,j\cols(x),j|]+mu[t,j]+U[t,j]
            Ystar[t,j]=v
            if(hasmissing(v) | abs(v)>1e100) {
                Ystar[1,1]=.
                return
            }
            ind=(j-1)*(M.m+1)+1
            x[ind..(ind+M.m)]=v*(1,M.Z[t,.])
        }
    }
}


// Compatibility entry point for original native fixtures.
void ip19_simulate(struct ip19_model scalar M,string scalar method,
                   real matrix Ystar,real matrix Lstar)
{
    ip19_recursive_path(M,ip19_innovations(M,method,1),Ystar,Lstar)
}

real scalar ip19_find(string rowvector names, string scalar key)
{
    real scalar i,n,loc
    n=0; loc=0
    for(i=1;i<=cols(names);i++) {
        if(strlower(names[i])==strlower(key)) return(i)
    }
    // Accept a unique base variable name when the condition is lagged.
    for(i=1;i<=cols(names);i++) {
        if(strlen(names[i])>strlen(key)) {
            if(strlower(substr(names[i],strlen(names[i])-strlen(key),.))=="."+strlower(key)) {
                n=n+1; loc=i
            }
        }
    }
    if(n==1) return(loc)
    return(0)
}

// Interpolated midpoint percentiles. Input must already be sorted.
real scalar ip19_mid(real colvector v,real scalar p)
{
    real scalar a,k
    a=rows(v)*p/100+.5
    if(a<=1) return(v[1])
    if(a>=rows(v)) return(v[rows(v)])
    k=floor(a)
    return(v[k]+(a-k)*(v[k+1]-v[k]))
}

real rowvector ip19_bounds(real colvector v,real scalar level,string scalar rule)
{
    real colvector x
    real rowvector best, pair
    real scalar a,i
    x=sort(v,1)
    a=(100-level)/2
    if(rule=="stata") return((ip19_pct(x,a),ip19_pct(x,100-a)))
    if(rule=="percentile") return((ip19_mid(x,a),ip19_mid(x,100-a)))
    best=(ip19_mid(x,0),ip19_mid(x,level))
    for(i=1;i<=round((100-level)*10,1);i++) {
        pair=(ip19_mid(x,i/10),ip19_mid(x,level+i/10))
        if(pair[2]-pair[1]<best[2]-best[1]) best=pair
    }
    return(best)
}

// Counterfactual estimator: the generator never depends on this switch.
struct ip19_model scalar ip19_refitmodel(struct ip19_model scalar M,string scalar refit)
{
    struct ip19_model scalar R
    R=M
    if(refit=="pooled" & M.fe) {
        R.fe=0
        R.W=(M.W,J(M.n,1,1))
        R.wnames=(M.wnames,"_cons")
        R.dnames=(M.dnames,"_cons")
    }
    return(R)
}

// Split each panel's usable rows into chronological halves. Supply the original
// lag history to each subfit, including lags before the half boundary.
struct ip19_model scalar ip19_submodel(struct ip19_model scalar M,real colvector ix)
{
    struct ip19_model scalar R
    R=M
    R.Y=M.Y[ix,.]; R.L=M.L[ix,.]; R.Z=M.Z[ix,.]
    R.W=J(rows(ix),0,.)
    if(cols(M.W)>0) R.W=M.W[ix,.]
    R.id=M.id[ix]; R.time=M.time[ix]
    R.n=rows(ix); R.panels=panelsetup(R.id,1); R.G=rows(R.panels)
    return(R)
}

struct ip19_fit scalar ip19_spj(struct ip19_model scalar M,real matrix Y,real matrix L,
                               struct ip19_fit scalar F)
{
    struct ip19_model scalar A,B
    struct ip19_fit scalar FA,FB,R
    real colvector i1,i2
    real scalar g,a,b,c,eq,j,nabs
    real matrix X,D,XA,DA,XB,DB,raw
    real rowvector ix,ia,ib
    R=F
    R.ok=0
    R.message="SPJ requires at least four usable rows per panel and identical identified regressors in both halves."
    if(!M.fe | min(M.panels[.,2]-M.panels[.,1]:+1)<4) return(R)
    i1=J(0,1,.); i2=J(0,1,.)
    for(g=1;g<=M.G;g++) {
        a=M.panels[g,1]; b=M.panels[g,2]; c=a+floor((b-a+1)/2)-1
        i1=(i1\(a::c)); i2=(i2\((c+1)::b))
    }
    A=ip19_submodel(M,i1); B=ip19_submodel(M,i2)
    FA=ip19_estimate(A,Y[i1,.],L[i1,.],0)
    FB=ip19_estimate(B,Y[i2,.],L[i2,.],0)
    if(!FA.ok | !FB.ok) return(R)
    X=(ip19_expand((Y,L),M.Z),M.W); D=ip19_within(X,M.panels)
    XA=X[i1,.]; DA=ip19_within(XA,A.panels)
    XB=X[i2,.]; DB=ip19_within(XB,B.panels)
    nabs=0
    for(eq=1;eq<=M.q;eq++) {
        ix=ip19_active(M,X,D,eq,nabs)
        ia=ip19_active(A,XA,DA,eq,nabs)
        ib=ip19_active(B,XB,DB,eq,nabs)
        if(cols(ix)!=cols(ia) | cols(ix)!=cols(ib)) return(R)
        if(sum(ix:!=ia)>0 | sum(ix:!=ib)>0) return(R)
    }
    R.B=2*F.B-(FA.B+FB.B)/2
    raw=Y-X*R.B
    R.E=ip19_within(raw,M.panels)
    for(g=1;g<=M.G;g++) {
        a=M.panels[g,1]; b=M.panels[g,2]
        R.alpha[|a,1\b,M.q|]=J(b-a+1,1,1)*mean(raw[|a,1\b,M.q|])
    }
    // Full sample residual scale evaluated at corrected slopes, not a separately
    // bias-corrected variance. No conventional Wald covariance is claimed for SPJ.
    R.sig=colsum(R.E:^2):/F.df
    if(hasmissing(R.B) | hasmissing(R.sig) | min(R.sig)<=0) return(R)
    R.ok=1; R.message=""
    return(R)
}

// Full stacked coefficient influence vectors for conventional FE-OLS slopes.
// HC0, panel-cluster CR0 or calendar Bartlett-HAC; cross-equation covariance
// retained. These are used only for the IRF bootstrap-t, not for e(V).
real matrix ip19_scorecov(struct ip19_model scalar M,struct ip19_fit scalar F,
                         real matrix Y,real matrix L,string scalar method,real scalar bl)
{
    real matrix X,D,S,Xj,Xs,G,Vi,V,Q,SS,Qlag,Qlead,A
    real rowvector ix,sc
    real scalar d,K,eq,rnk,absorb,g,a,b,h,H,i
    X=(ip19_expand((Y,L),M.Z),M.W)
    D=X
    if(M.fe) D=ip19_within(X,M.panels)
    d=cols(X); K=d*M.q
    if(M.n*K>20000000) return(J(1,1,.))
    S=J(M.n,K,0); absorb=0
    for(eq=1;eq<=M.q;eq++) {
        ix=ip19_active(M,X,D,eq,absorb)
        Xj=D[.,ix]
        sc=sqrt(colsum(Xj:^2))
        if(min(sc)<=0 | hasmissing(sc)) return(J(1,1,.))
        Xs=Xj:/sc
        G=quadcross(Xs,Xs)
        Vi=qrinv(G,rnk)
        if(rnk!=cols(ix) | hasmissing(Vi)) return(J(1,1,.))
        S[.,(eq-1)*d:+ix]=((Xs:*F.E[.,eq])*Vi):/sc
    }
    if(method=="clusterwild") {
        Q=J(M.G,K,0)
        for(g=1;g<=M.G;g++) {
            a=M.panels[g,1]; b=M.panels[g,2]
            Q[g,.]=colsum(S[|a,1\b,K|])
        }
        V=quadcross(Q,Q)
    }
    else if(method=="timewild" | method=="blockwild") {
        H=max(M.time)
        if(H*K>20000000) return(J(1,1,.))
        Q=J(H,K,0)
        for(i=1;i<=M.n;i++) Q[M.time[i],.]=Q[M.time[i],.]+S[i,.]
        V=quadcross(Q,Q)
        if(method=="blockwild") {
            for(h=1;h<bl;h++) {
                A=quadcross(Q[(h+1)..H,.],Q[1..(H-h),.])
                V=V+(1-h/bl)*(A+A')
            }
        }
    }
    else V=quadcross(S,S)
    return((V+V')/2)
}

// Analytic derivative of a unit-impact structural IRF with respect to vec(B).
// At h=0 A0*y0=e_shock*size; at h>0 A0*yh=sum A_l*y_(h-l).
// For every h, derivative rhs includes dC0*yh and dC_l*y_(h-l).
real matrix ip19_gradient(struct ip19_model scalar M,struct ip19_fit scalar F,
        real rowvector z,real scalar shock,real scalar resp,real scalar horizon,
        real scalar size,real scalar cumulative)
{
    real matrix C,A0i,YY,GG,R,Out,Cl
    real colvector v
    real rowvector a,ix
    real scalar q,d,K,h,l,j,eq,k,st
    q=M.q; d=rows(F.B); K=q*d
    C=ip19_condcoef(M,F.B,z)
    A0i=lusolve(I(q)-C[.,1..q],I(q))
    if(hasmissing(A0i)) return(J(horizon+1,K,.))
    a=(1,z); YY=J(horizon+1,q,0); GG=J((horizon+1)*q,K,0)
    Out=J(horizon+1,K,0)
    v=J(q,1,0); v[shock]=size
    YY[1,.]=(A0i*v)'
    for(h=0;h<=horizon;h++) {
        if(h>0) {
            v=J(q,1,0)
            for(l=1;l<=min((h,M.p));l++) {
                Cl=C[.,(l*q+1)..((l+1)*q)]
                v=v+Cl*YY[h-l+1,.]'
            }
            YY[h+1,.]=(A0i*v)'
        }
        R=J(q,K,0)
        for(l=0;l<=min((h,M.p));l++) {
            if(l>0) {
                Cl=C[.,(l*q+1)..((l+1)*q)]
                R=R+Cl*GG[((h-l)*q+1)..((h-l+1)*q),.]
            }
            for(j=1;j<=q;j++) {
                // Restricted structural columns have zero variance, so need no derivatives.
                for(eq=1;eq<=q;eq++) {
                    if(l==0 & j>=eq) continue
                    st=(eq-1)*d+(l*q+j-1)*(M.m+1)+1
                    ix=st..(st+M.m)
                    for(k=1;k<=M.m+1;k++) {
                        if(M.R[eq,(j-1)*(M.m+1)+k]==0) {
                            R[eq,ix[k]]=R[eq,ix[k]]+a[k]*YY[h-l+1,j]
                        }
                    }
                }
            }
        }
        GG[(h*q+1)..((h+1)*q),.]=A0i*R
        Out[h+1,.]=GG[h*q+resp,.]
        if(cumulative & h>0) Out[h+1,.]=Out[h+1,.]+Out[h,.]
    }
    return(Out)
}

real matrix ip19_student_se(struct ip19_model scalar M,struct ip19_fit scalar F,
        real matrix Y,real matrix L,real rowvector zl,real rowvector zh,
        real scalar shock,real scalar resp,real scalar horizon,real scalar size,
        real scalar cum,string scalar method,real scalar bl)
{
    real matrix V,A,B,D,Out
    real colvector v
    real scalar j,i
    V=ip19_scorecov(M,F,Y,L,method,bl)
    if(hasmissing(V)) return(J(horizon+1,3,.))
    A=ip19_gradient(M,F,zl,shock,resp,horizon,size,cum)
    B=ip19_gradient(M,F,zh,shock,resp,horizon,size,cum)
    Out=J(horizon+1,3,.)
    for(j=1;j<=3;j++) {
        if(j==1) D=A
        else if(j==2) D=B
        else D=B-A
        v=rowsum((D*V):*D)
        for(i=1;i<=rows(v);i++) {
            if(v[i]<0 & abs(v[i])<1e-12*max((1,max(abs(v))))) v[i]=0
            if(v[i]>=0 & v[i]<.) Out[i,j]=sqrt(v[i])
        }
    }
    return(Out)
}

// All CI constructions use the same midpoint empirical quantile convention for
// new basic/studentized options. Studentized v contains signed bootstrap t draws.
real rowvector ip19_interval(real colvector v,real scalar level,string scalar rule,
                            real scalar point,real scalar se)
{
    real rowvector ab
    if(rule=="basic" | rule=="studentized") {
        ab=ip19_bounds(v,level,"percentile")
        if(rule=="basic") return(2*point:-ab[(2,1)])
        return(point:-se*ab[(2,1)])
    }
    return(ip19_bounds(v,level,rule))
}


// Common grid for participating panels. Only simulation uses filled Z.
// The original complete-case map is reapplied to both Y and its lags.
struct ip19_grid {
    real scalar T,ok
    real matrix Z,X0,V0
    real colvector map
}
struct ip19_grid scalar ip19_grid_build(struct ip19_model scalar M)
{
    struct ip19_grid scalar D
    real matrix raw,Z,L,X,V,Yraw
    real colvector ix,ii,dates,good,rowsg
    real scalar g,j,t,u,a,b,k,H,base,first,last
    D.ok=0
    raw=st_data(.,tokens(st_local("id")+" "+st_local("tv")+" "+st_local("zvars")+" "+st_local("varlist")),st_local("scope"))
    dates=raw[.,2]
    if(missing(strtoreal(st_local("step"))) | strtoreal(st_local("step"))<=0) return(D)
    first=min(dates)
    last=max(dates)
    base=min((first,min(st_data(.,st_local("tv"),st_local("touse")))-M.p*strtoreal(st_local("step"))))
    H=round((last-base)/strtoreal(st_local("step")),1)+1
    if(missing(H) | H<=M.p | H*M.G*(M.q*M.p+M.m+1)>50000000) return(D)
    D.T=H
    D.Z=J(H*M.G,M.m,.)
    D.X0=J(M.G,M.q*M.p*(M.m+1),.)
    D.V0=J(M.G,M.q*M.p,.)
    D.map=J(M.n,1,.)
    dates=round((dates:-base):/strtoreal(st_local("step")),1):+1
    rowsg=round((st_data(.,st_local("tv"),st_local("touse")):-base):/strtoreal(st_local("step")),1):+1
    for(g=1;g<=M.G;g++) {
        a=M.panels[g,1]; b=M.panels[g,2]
        ix=selectindex(raw[.,1]:==M.id[a])
        ii=dates[ix]
        Z=J(H,M.m,.); L=J(H,M.p*M.q,.)
        // The TS operator has already been evaluated on actual source rows.
        // Do not create a lagged interaction at a structurally absent date.
        Z[ii,.]=raw[ix,3..(2+M.m)]
        Yraw=J(H,M.q,.)
        Yraw[ii,.]=raw[ix,(3+M.m)..cols(raw)]
        for(u=1;u<=M.p;u++) L[(u+1)..H,((u-1)*M.q+1)..(u*M.q)]=Yraw[1..(H-u),.]
        D.map[a..b]=rowsg[a..b]:+(g-1)*H
        // Restore the observed history required by if/in at entry.
        for(u=a;u<=b;u++) L[rowsg[u],.]=M.L[u,.]
        // Build raw lag blocks on the rectangular grid, including missing dates.
        V=L[(M.p+1)..H,.]
        X=ip19_expand(V,Z[(M.p+1)..H,.])
        if(M.fe) {
            for(j=1;j<=cols(X);j++) {
                good=selectindex(X[.,j]:<.)
                if(!length(good)) return(D)
                X[good,j]=X[good,j]:-mean(X[good,j])
            }
            for(j=1;j<=cols(V);j++) {
                good=selectindex(V[.,j]:<.)
                if(!length(good)) return(D)
                V[good,j]=V[good,j]:-mean(V[good,j])
            }
        }
        good=selectindex(rowmissing(X):==0)
        if(!length(good)) return(D)
        D.X0[g,.]=X[good[1],.]
        D.V0[g,.]=V[good[1],.]
        for(j=1;j<=M.m;j++) {
            good=selectindex(Z[.,j]:<.)
            if(!length(good)) return(D)
            k=1
            for(t=1;t<=H;t++) {
                while(k<length(good)) {
                    if(abs(good[k+1]-t)>abs(good[k]-t)) break
                    k++
                }
                Z[t,j]=Z[good[k],j]
            }
        }
        D.Z[((g-1)*H+1)..(g*H),.]=Z
    }
    D.ok=1
    return(D)
}

void ip19_tw_path(struct ip19_model scalar M,struct ip19_grid scalar D,
                 real matrix U,real matrix Y,real matrix L)
{
    real matrix ys
    real rowvector x,v,z
    real scalar g,t,j,l,n,d,i
    n=D.T*M.G
    ys=J(n,M.q,0)
    d=M.q*(M.m+1)
    for(g=1;g<=M.G;g++) {
        x=D.X0[g,.]; v=D.V0[g,.]
        for(t=1;t<=D.T;t++) {
            i=(g-1)*D.T+t
            z=D.Z[i,.]
            x=(J(1,d,0),x)
            for(j=1;j<=M.q;j++) {
                ys[i,j]=x*M.F.B[|1,j\cols(x),j|]+U[i,j]
                if(abs(ys[i,j])>1e100) {
                    Y=J(1,1,.); L=Y
                    return
                }
                x[((j-1)*(M.m+1)+1)..(j*(M.m+1))]=ys[i,j]*(1,z)
            }
            if(M.p==1) v=ys[i,.]
            else v=(ys[i,.],v[1..(M.q*(M.p-1))])
            x=ip19_expand(v,z)
        }
    }
    Y=ys[D.map,.]
    L=M.L
    for(l=1;l<=M.p;l++) L[.,((l-1)*M.q+1)..(l*M.q)]=ys[D.map:-l,.]
}

void ip19_tw_sim(struct ip19_model scalar M,struct ip19_grid scalar D,
                 string scalar method,real matrix Y,real matrix L)
{
    real matrix pool
    real rowvector sc
    real colvector take
    real scalar n
    pool=M.F.E
    if(method=="grid_gaussian") {
        sc=sqrt(colsum((pool:-mean(pool)):^2)/(M.n-1))
        pool=rnormal(M.n,M.q,0,1):*sc
    }
    n=D.T*M.G
    take=floor(runiform(n,1)*M.n):+1
    ip19_tw_path(M,D,pool[take,.],Y,L)
}

void ip19_irf_stata(string scalar token, string scalar impulse, string scalar response,
    string scalar condition, real scalar qlo, real scalar qhi, real scalar useat,
    real scalar alo, real scalar ahi, string scalar scenname,
    real scalar horizon, real scalar size, real scalar stdshock, real scalar cum,
    string scalar method, real scalar reps, real scalar level, string scalar center,
    real scalar stableonly, string scalar tableout, string scalar pointout,
    string scalar meanout, string scalar scenarioout, string scalar rawout,
    string scalar Btargetout, string scalar seout)
{
    external struct ip19_model scalar IP19_MODEL
    external real matrix IP19_DRAWS, IP19_SEDRAWS
    external real colvector IP19_ATTEMPTS
    struct ip19_model scalar M
    struct ip19_fit scalar F, originalfit, targetfit
    struct ip19_curves scalar lo,hi,blo,bhi,rawlo,rawhi
    struct ip19_grid scalar grid
    struct ip19_model scalar refit
    real scalar ongrid,spj,student,bl,studentfailed,validt,eps
    string scalar rule,refitmode
    real scalar j,k,ish,ires,ic,b,H,success,failed,unstable,tail,idx
    real matrix scen,Ys,Ls,draws,T,P,Means,CI,Raw,PSE,DSE,SEdraws,TD
    real colvector attempts,x
    real rowvector zlo,zhi,v,pvec,sevec,dsevec,trow
    st_local("ip19_ok","0"); st_local("ip19_msg","IRF computation failed.")
    M=IP19_MODEL
    if(M.token!=token | M.n==0 | M.n>=.) {
        st_local("ip19_msg","No matching model in Mata. Rerun the integrated ipvar command.")
        return
    }
    if(M.m==0) {
        st_local("ip19_msg","Conditional comparisons require interact() in ipvar.")
        return
    }
    ish=ip19_find(M.ynames,impulse); ires=ip19_find(M.ynames,response)
    if(!ish | !ires) {
        st_local("ip19_msg","impulse() and response() must name endogenous variables.")
        return
    }
    ic=1
    if(strlen(condition)) ic=ip19_find(M.znames,condition)
    if(!ic) {
        st_local("ip19_msg","condition() is not an unambiguous interaction variable.")
        return
    }
    if(strlen(scenname)) {
        scen=st_matrix(scenname)
        if(rows(scen)!=2 | cols(scen)!=M.m | hasmissing(scen)) {
            st_local("ip19_msg","scenarios() must name a finite 2 x K matrix (low row, high row).")
            return
        }
    }
    else {
        zlo=J(1,M.m,.)
        for(j=1;j<=M.m;j++) zlo[j]=ip19_pct(M.Z[.,j],50)
        zhi=zlo
        if(useat) {
            zlo[ic]=alo
            zhi[ic]=ahi
        }
        else {
            zlo[ic]=ip19_pct(M.Z[.,ic],qlo)
            zhi[ic]=ip19_pct(M.Z[.,ic],qhi)
        }
        scen=(zlo\zhi)
    }
    zlo=scen[1,.]; zhi=scen[2,.]
    for(j=1;j<=M.m;j++) {
        if(min(scen[.,j])<min(M.Z[.,j]) | max(scen[.,j])>max(M.Z[.,j]))
            printf("Warning: a scenario for %s is outside its sample range.\n",M.znames[j])
    }
    if(sum(zlo:!=zhi)==0) printf("Note: scenarios coincide; differences will be zero.\n")
    originalfit=M.F
    rawlo=ip19_irf(M,originalfit,zlo,ish,ires,horizon,size,stdshock,cum)
    rawhi=ip19_irf(M,originalfit,zhi,ish,ires,horizon,size,stdshock,cum)
    if(!rawlo.ok | !rawhi.ok) {
        st_local("ip19_msg","Nonfinite original IRF; check model magnitudes.")
        return
    }
    Raw=(rawlo.irf,rawhi.irf,rawhi.irf-rawlo.irf)
    spj=(st_local("biascorrect")=="spj")
    targetfit=originalfit
    if(spj) {
        targetfit=ip19_spj(M,M.Y,M.L,originalfit)
        if(!targetfit.ok) {
            st_local("ip19_msg",targetfit.message)
            return
        }
        // Corrected coefficients generate the artificial path. Keep IP19_MODEL
        // and e(b), e(V), e(B_struct) as the original FE-OLS fit.
        M.F=targetfit
    }
    lo=ip19_irf(M,targetfit,zlo,ish,ires,horizon,size,stdshock,cum)
    hi=ip19_irf(M,targetfit,zhi,ish,ires,horizon,size,stdshock,cum)
    if(!lo.ok | !hi.ok) {
        st_local("ip19_msg","Nonfinite target IRF; check model magnitudes.")
        return
    }
    if(lo.rho>=1 | hi.rho>=1) printf("Warning: target frozen model unstable in at least one scenario.\n")
    H=horizon+1; success=0; failed=0; unstable=0; studentfailed=0
    rule=st_local("citype")
    student=(rule=="studentized")
    ongrid=(method=="grid_gaussian" | method=="grid_residual")
    bl=strtoreal(st_local("blocklength"))
    refitmode=st_local("refit")
    if((method=="timewild" | method=="blockwild") &
       (hasmissing(M.time) | max(M.time)>100000 | min(M.time)<1 |
        (method=="blockwild" & bl>max(M.time)))) {
        st_local("ip19_msg","Invalid/too large calendar for time wild bootstrap or blocklength exceeds calendar span.")
        return
    }
    if(method=="clusterwild" & M.G<2) {
        st_local("ip19_msg","clusterwild requires at least two panels.")
        return
    }
    if((method=="timewild" | method=="blockwild") & min(M.time)==max(M.time)) {
        st_local("ip19_msg","Time wild bootstrap needs at least two distinct dates.")
        return
    }
    if(ongrid & reps>0) {
        grid=ip19_grid_build(M)
        if(!grid.ok) {
            st_local("ip19_msg","Common time grid too large or initial lag history unavailable. Check delta and sample.")
            return
        }
    }
    refit=ip19_refitmodel(M,refitmode)
    P=(lo.irf,hi.irf,hi.irf-lo.irf)
    pvec=(P[.,1]',P[.,2]',P[.,3]')
    PSE=J(H,3,.)
    if(student) {
        PSE=ip19_student_se(M,targetfit,M.Y,M.L,zlo,zhi,ish,ires,horizon,size,cum,method,bl)
        if(hasmissing(PSE)) {
            st_local("ip19_msg","Original delta-method IRF standard error not available.")
            return
        }
    }
    sevec=(PSE[.,1]',PSE[.,2]',PSE[.,3]')
    draws=J(reps,3*H,.)
    SEdraws=J(0,3*H,.); TD=J(0,3*H,.)
    if(student) {
        SEdraws=J(reps,3*H,.); TD=J(reps,3*H,.)
    }
    attempts=J(reps,1,.)
    for(b=1;b<=reps;b++) {
        // Exactly one artificial path per attempt, irrespective of the refit.
        if(ongrid) ip19_tw_sim(M,grid,method,Ys,Ls)
        else ip19_recursive_path(M,ip19_innovations(M,method,bl),Ys,Ls)
        if(hasmissing(Ys) | hasmissing(Ls)) {
            failed++
            continue
        }
        F=ip19_estimate(refit,Ys,Ls,0)
        if(!F.ok) {
            failed++
            continue
        }
        if(spj) {
            F=ip19_spj(refit,Ys,Ls,F)
            if(!F.ok) {
                failed++
                continue
            }
        }
        blo=ip19_irf(refit,F,zlo,ish,ires,horizon,size,stdshock,cum)
        bhi=ip19_irf(refit,F,zhi,ish,ires,horizon,size,stdshock,cum)
        if(!blo.ok | !bhi.ok) {
            failed++
            continue
        }
        if(blo.rho>=1 | bhi.rho>=1) {
            unstable++
            if(stableonly) continue
        }
        v=(blo.irf',bhi.irf',(bhi.irf-blo.irf)')
        if(student) {
            DSE=ip19_student_se(refit,F,Ys,Ls,zlo,zhi,ish,ires,horizon,size,cum,method,bl)
            dsevec=(DSE[.,1]',DSE[.,2]',DSE[.,3]')
            validt=1; trow=J(1,3*H,.)
            if(hasmissing(dsevec)) validt=0
            else {
                for(idx=1;idx<=3*H;idx++) {
                    eps=1e-12*(1+abs(pvec[idx]))
                    if(sevec[idx]<=eps) {
                        // Only accept a degenerate statistic if both original
                        // and draw SE are zero and the draw equals the target.
                        if(dsevec[idx]<=eps & abs(v[idx]-pvec[idx])<=eps) trow[idx]=0
                        else validt=0
                    }
                    else if(dsevec[idx]<=eps) validt=0
                    else trow[idx]=(v[idx]-pvec[idx])/dsevec[idx]
                }
            }
            if(!validt | hasmissing(trow)) {
                failed++; studentfailed++
                continue
            }
            SEdraws[success+1,.]=dsevec
            TD[success+1,.]=trow
        }
        success++
        draws[success,.]=v
        attempts[success]=b
        if(mod(b,100)==0) printf("Bootstrap: %g / %g attempts\n",b,reps)
    }
    if(reps>0 & success==0) {
        st_local("ip19_msg","No valid bootstrap replications. Inspect stability, identification and studentization.")
        return
    }
    Means=J(H,3,.)
    CI=J(H,6,.)
    T=P
    IP19_DRAWS=J(0,3*H,.); IP19_SEDRAWS=J(0,3*H,.)
    IP19_ATTEMPTS=J(0,1,.)
    if(success>0) {
        draws=draws[|1,1\success,3*H|]
        IP19_DRAWS=draws
        IP19_ATTEMPTS=attempts[1..success]
        if(student) {
            TD=TD[|1,1\success,3*H|]
            IP19_SEDRAWS=SEdraws[|1,1\success,3*H|]
        }
        for(j=1;j<=3;j++) {
            for(k=1;k<=H;k++) {
                idx=(j-1)*H+k
                x=draws[.,idx]
                Means[k,j]=mean(x)
                if(student) {
                    if(PSE[k,j]<=1e-12*(1+abs(P[k,j]))) CI[k,(2*j-1)..(2*j)]=(P[k,j],P[k,j])
                    else CI[k,(2*j-1)..(2*j)]=ip19_interval(TD[.,idx],level,rule,P[k,j],PSE[k,j])
                }
                else CI[k,(2*j-1)..(2*j)]=ip19_interval(x,level,rule,P[k,j],.)
                if(center=="mean") T[k,j]=Means[k,j]
                if(center=="median") T[k,j]=ip19_pct(x,50)
            }
        }
    }
    // For center(median), difference is median of paired differences (not
    // difference of marginal medians); for mean/original equality is exact.
    T=((0::horizon),T[.,1],CI[.,1..2],T[.,2],CI[.,3..4],T[.,3],CI[.,5..6])
    st_matrix(tableout,T); st_matrix(pointout,P); st_matrix(meanout,Means)
    st_matrix(scenarioout,scen)
    st_matrix(rawout,Raw)
    st_matrix(Btargetout,targetfit.B)
    st_matrixrowstripe(Btargetout,(J(cols(M.dnames),1,""),M.dnames'))
    st_matrixcolstripe(Btargetout,(J(M.q,1,""),M.ynames'))
    st_matrix(seout,PSE)
    st_local("ip19_studentfailed",strofreal(studentfailed))
    st_local("ip19_success",strofreal(success))
    st_local("ip19_failed",strofreal(failed))
    st_local("ip19_unstable",strofreal(unstable))
    st_local("ip19_rholo",strofreal(lo.rho,"%16.10g"))
    st_local("ip19_rhohi",strofreal(hi.rho,"%16.10g"))
    st_local("ip19_zlabel",M.znames[ic])
    st_local("ip19_ok","1")
}

void ip19_export_draws()
{
    external real matrix IP19_DRAWS,IP19_SEDRAWS
    external real colvector IP19_ATTEMPTS
    real scalar H,n,j,i,student
    real matrix D
    real rowvector inds
    n=rows(IP19_DRAWS)
    H=cols(IP19_DRAWS)/3
    if(n==0) return
    student=(rows(IP19_SEDRAWS)==n)
    // Original "draw" remains a sequential valid index; "attempt" matches
    // artificial paths across refit choices even when successful draws differ.
    D=J(n*H,6+3*student,.)
    for(i=1;i<=n;i++) {
        for(j=1;j<=H;j++) {
            D[(i-1)*H+j,1..6]=(i,j-1,IP19_DRAWS[i,j],IP19_DRAWS[i,H+j],IP19_DRAWS[i,2*H+j],IP19_ATTEMPTS[i])
            if(student) D[(i-1)*H+j,7..9]=(IP19_SEDRAWS[i,j],IP19_SEDRAWS[i,H+j],IP19_SEDRAWS[i,2*H+j])
        }
    }
    st_addobs(rows(D))
    inds=st_addvar("double",("draw","horizon","low","high","difference","attempt"))
    if(student) inds=(inds,st_addvar("double",("se_low","se_high","se_difference")))
    st_store(.,inds,D)
}

// ---- Presentation only. No changes to the model, stripes or posted results. ----
// Build labels in full design order, then look up each *posted* coefficient
// by its key. A zero restriction or an absorbed control can remove a different
// subset in each equation. Never assume equal equation lengths.
string colvector ip19_display_terms(string colvector keys)
{
    string rowvector y,z,x
    string colvector design,labels,out
    string matrix stripes
    string scalar base,prefix
    real scalar p,l,j,k,r
    real colvector pos

    y=tokens(st_global("e(depvars)"))
    z=tokens(st_global("e(interact)"))
    x=tokens(st_global("e(exog)"))
    p=st_numscalar("e(lags)")
    stripes=st_matrixrowstripe("e(B_struct)")
    design=stripes[.,2]
    labels=J(rows(design),1,"")
    r=0
    for(l=0;l<=p;l++) {
        prefix=""
        if(l==1) prefix="L."
        if(l>1) prefix="L"+strofreal(l)+"."
        for(j=1;j<=cols(y);j++) {
            base=prefix+y[j]
            r=r+1
            labels[r]=base
            for(k=1;k<=cols(z);k++) {
                r=r+1
                labels[r]=base+"#"+z[k]
            }
        }
    }
    if(st_numscalar("e(zcontrol)")) {
        for(k=1;k<=cols(z);k++) {
            r=r+1
            labels[r]=z[k]
        }
    }
    for(k=1;k<=cols(x);k++) {
        r=r+1
        labels[r]=x[k]
    }
    if(!st_numscalar("e(fe)")) {
        r=r+1
        labels[r]="_cons"
    }
    if(r!=rows(design)) return(J(0,1,""))
    out=J(rows(keys),1,"")
    for(j=1;j<=rows(keys);j++) {
        pos=selectindex(design:==keys[j])
        if(rows(pos)!=1) return(J(0,1,""))
        out[j]=labels[pos[1]]
    }
    return(out)
}

// Respect display columns (including multibyte names). Never shorten a
// variable name or hide the lag on either side of an interaction.
void ip19_show_name(string scalar s, real scalar width)
{
    string scalar chunk,rest
    rest=s
    while(udstrlen(rest)>width) {
        chunk=udsubstr(rest,1,width)
        printf("{txt}%s\n",chunk)
        rest=usubstr(rest,ustrlen(chunk)+1,.)
    }
    printf("{txt}%s\n",rest)
}

void ip19_show_line(string scalar label, string scalar values,
                    real scalar w, real scalar width)
{
    string scalar last,first,fmt
    real scalar mark
    fmt="%-"+strofreal(w)+"uds"
    last=label
    if(udstrlen(last)>w) {
        mark=strpos(label,"#")
        if(mark>1) {
            first=substr(label,1,mark-1)
            last=substr(label,mark,.)
            if(udstrlen(first)<=w & udstrlen(last)<=w) {
                printf("{txt}%s {c |}\n",sprintf(fmt,first))
                if(udstrlen(last)+2<=w) last="  "+last
            }
            else last=label
        }
        if(udstrlen(last)>w) {
            ip19_show_name(label,width)
            last=""
        }
    }
    printf("{txt}%s {c |} {res}%s{txt}\n",sprintf(fmt,last),values)
}

void ip19_show_coef()
{
    string matrix stripe
    string colvector term
    string scalar cf,sf,pf,head,ci,eq,b,se,stat,prob,ll,ul,nums,fmt,guide
    real matrix T
    real scalar i,w,width,n,lev,eqno,spacious
    T=st_matrix("r(table)")
    stripe=st_matrixcolstripe("e(b)")
    if(rows(T)<6 | cols(T)!=rows(stripe) | !cols(T)) return
    if(any(T[1,.]:!=st_matrix("e(b)"))) return
    term=ip19_display_terms(stripe[.,2])
    if(rows(term)!=cols(T)) return

    cf=st_global("c(cformat)")
    sf=st_global("c(sformat)")
    pf=st_global("c(pformat)")
    if(cf=="") cf="%9.0g"
    if(sf=="") sf="%7.2f"
    if(pf=="") pf="%5.3f"
    lev=st_numscalar("r(level)")
    if(missing(lev)) lev=st_numscalar("c(level)")
    ci=sprintf("[%g%% conf. interval]",lev)
    if(udstrlen(ci)>20) ci=sprintf("[%g%% CI]",lev)
    width=st_numscalar("c(linesize)")
    spacious=(width>=80 & max(udstrlen(term))<=width-65)
    if(spacious) head=sprintf("%11s  %9s  %8s  %5s   %~20uds","Coefficient","Std. err.","z","P>|z|",ci)
    else head=sprintf("%9s %9s %8s %5s %~20uds","Estimate","Std. err.","z","P>|z|",ci)
    w=min((max((16,max(udstrlen(term)))),width-3-udstrlen(head)))
    n=w+3+udstrlen(head)
    if(w>=9) fmt="%-"+strofreal(w)+"uds"

    printf("\n{txt}Conventional OLS standard errors\n")
    guide="L. = first lag"
    if(st_numscalar("e(lags)")>1) guide=guide+"    L2. = second lag"
    if(st_numscalar("e(n_interact)")>0) {
        if(udstrlen(guide)+19>width) {
            printf("{txt}%s\n",guide)
            guide="# = interaction"
        }
        else guide=guide+"    # = interaction"
    }
    printf("{txt}%s\n",guide)
    eq=""
    eqno=0
    for(i=1;i<=cols(T);i++) {
        if(stripe[i,1]!=eq) {
            eq=stripe[i,1]
            eqno=eqno+1
            if(udstrlen(eq)+35<=width) printf("\n{txt}Equation %g   Dependent variable   {res}%s{txt}\n",eqno,eq)
            else {
                printf("\n{txt}Equation %g   Dependent variable\n",eqno)
                ip19_show_name(eq,width)
            }
            printf("{txt}{hline %g}\n",n)
            if(w>=9) {
                printf("{txt}%s {c |} %s\n",sprintf(fmt,"Term"),head)
                printf("{txt}{hline %g}{c +}{hline %g}\n",w+1,n-w-2)
            }
        }
        b=strtrim(sprintf(cf,T[1,i]))
        se=strtrim(sprintf(cf,T[2,i]))
        stat=strtrim(sprintf(sf,T[3,i]))
        prob=strtrim(sprintf(pf,T[4,i]))
        ll=strtrim(sprintf(cf,T[5,i]))
        ul=strtrim(sprintf(cf,T[6,i]))
        if(w>=9) {
            if(spacious) nums=sprintf("%11s  %9s  %8s  %5s   %9s  %9s",b,se,stat,prob,ll,ul)
            else nums=sprintf("%9s %9s %8s %5s %9s  %9s",b,se,stat,prob,ll,ul)
            ip19_show_line(term[i],nums,w,width)
        }
        else {
            ip19_show_name(term[i],width)
            printf("{txt}  Estimate {res}%9s{txt}   SE {res}%9s\n",b,se)
            printf("{txt}  z        {res}%9s{txt}    p {res}%9s\n",stat,prob)
            printf("{txt}  %g%% CI    {res}[%s, %s]{txt}\n",lev,ll,ul)
        }
    }
    printf("{txt}{hline %g}\n",n)
    st_local("ip19_printed","1")
}

// One row per conditioning variable scales to many or lagged variables.
// Only the view is transposed. e(irf_scenarios) remains two by K.
void ip19_show_scenarios()
{
    real matrix S
    string rowvector z
    real scalar w,width,n,j
    string scalar a,b,fmt,nums
    z=tokens(st_global("e(interact)"))
    S=st_matrix("e(irf_scenarios)")
    a="Low"
    b="High"
    if(st_global("e(irf_scenario_source)")=="scenarios") {
        a="Scenario 1"
        b="Scenario 2"
    }
    width=st_numscalar("c(linesize)")
    w=min((max((16,max(udstrlen(z)))),width-29))
    n=w+29
    fmt="%-"+strofreal(w)+"uds"
    printf("{txt}{hline %g}\n",n)
    printf("{txt}%s {c |} %12s  %12s\n",sprintf(fmt,"Variable"),a,b)
    printf("{txt}{hline %g}{c +}{hline %g}\n",w+1,n-w-2)
    for(j=1;j<=cols(S);j++) {
        nums=sprintf("%12.0g  %12.0g",S[1,j],S[2,j])
        ip19_show_line(z[j],nums,w,width)
    }
    printf("{txt}{hline %g}{c +}{hline %g}\n",w+1,n-w-2)
    nums=sprintf("%12.5f  %12.5f",st_numscalar("e(irf_rho_low)"),st_numscalar("e(irf_rho_high)"))
    ip19_show_line("Spectral radius",nums,w,width)
    printf("{txt}{hline %g}\n",n)
}

end
