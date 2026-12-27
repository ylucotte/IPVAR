{smcl}
{* *! version 0.4.3 27dec2026}{...}
{vieweralsosee "[XT] xtset" "help xtset"}{...}
{vieweralsosee "[XT] xtvar" "help xtvar"}{...}
{vieweralsosee "[TS] var" "help var"}{...}
{vieweralsosee "[TS] irf create" "help irf create"}{...}
{vieweralsosee "Time-series operators" "help tsvarlist"}{...}
{vieweralsosee "[P] ereturn" "help ereturn"}{...}
{viewerjumpto "Description" "ipvar##description"}{...}
{viewerjumpto "Quick start" "ipvar##quick"}{...}
{viewerjumpto "Syntax" "ipvar##syntax"}{...}
{viewerjumpto "Options" "ipvar##options"}{...}
{viewerjumpto "    Model" "ipvar##model"}{...}
{viewerjumpto "    Impulse and response" "ipvar##shock"}{...}
{viewerjumpto "    Scenarios" "ipvar##scenario"}{...}
{viewerjumpto "    Bootstrap" "ipvar##inference"}{...}
{viewerjumpto "    Confidence intervals" "ipvar##intervals"}{...}
{viewerjumpto "    Reporting and graphs" "ipvar##graphs"}{...}
{viewerjumpto "    Saving results" "ipvar##files"}{...}
{viewerjumpto "Remarks and examples" "ipvar##remarks"}{...}
{viewerjumpto "    Model and estimation sample" "ipvar##sample"}{...}
{viewerjumpto "    Reading the coefficient table" "ipvar##tables"}{...}
{viewerjumpto "    Examples" "ipvar##examples"}{...}
{viewerjumpto "Methods and formulas" "ipvar##methods"}{...}
{viewerjumpto "Stored results" "ipvar##results"}{...}
{viewerjumpto "Author" "ipvar##author"}{...}
{viewerjumpto "References" "ipvar##refs"}{...}
{viewerjumpto "    Empirical applications" "ipvar##applications"}{...}
{title:Title}

{p2colset 5 15 17 2}{...}
{p2col:{bf:ipvar} {hline 2}}Interacted panel vector autoregression and conditional impulse responses{p_end}
{p2colreset}{...}

{marker description}{...}
{title:Description}

{pstd}
{cmd:ipvar} fits a recursive panel vector autoregression (VAR) by ordinary
least squares, equation by equation.  The order of the dependent variables
determines which variables can affect others in the same period.  Panel
fixed effects are included by default.{p_end}

{pstd}
In the basic interacted model, {cmd:interact(Z)} allows the slopes to
depend on one variable, {cmd:Z}.  Specify {cmd:impulse()} and
{cmd:response()} to compare the responses to the same shock at two
values of {cmd:Z}.  Both impulse-response functions (IRFs) come from a
single model fitted to the same estimation sample.{p_end}

{pstd}
By default, {it:Low} and {it:High} refer to the 20th and 80th percentiles
of the distribution of {cmd:Z} in the estimation sample.  At each horizon,
{cmd:ipvar} reports the IRF at the 80th percentile of {cmd:Z} minus the
IRF at its 20th percentile.  It computes pointwise bootstrap confidence
intervals for each IRF and for their difference.{p_end}

{pstd}
The model can also include several interaction variables.
With {cmd:interact(Z W)}, for example, you can compare responses at
two values of {cmd:Z} while holding {cmd:W} fixed, or change both
variables together.  See {help ipvar##scenario:Scenarios}.{p_end}

{pstd}
{help ipvar##syntax:Syntax}{space 3}{help ipvar##options:Options}{space 3}{help ipvar##examples:Examples}{space 3}{help ipvar##results:Stored results}{space 3}{help ipvar##author:Author}{space 3}{help ipvar##refs:References}{p_end}

{marker quick}{...}
{title:Quick start}

{pstd}Declare a panel with identifier {cmd:id} and time variable {cmd:time}{p_end}
{phang2}{cmd:. xtset id time}{p_end}

{pstd}Fit a two-lag panel VAR with slopes that vary with {cmd:Z}{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z)}{p_end}

{pstd}Also include {cmd:Z} as an additive regressor in both equations{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol}{p_end}

{pstd}Compare the response of {cmd:X2} to a unit shock in {cmd:X1} at the 20th and 80th percentiles of {cmd:Z}, initially without confidence intervals{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol impulse(X1) response(X2) reps(0)}{p_end}

{pstd}Compare two fixed values of {cmd:Z} and obtain 95% intervals using 1,000 wild bootstrap attempts{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol impulse(X1) response(X2) at(-.5 .5) bootstrap(wild) seed(1430)}{p_end}

{pstd}List the scenario values and the results by horizon{p_end}
{phang2}{cmd:. matrix list e(irf_scenarios)}{p_end}
{phang2}{cmd:. matrix list e(irf_table)}{p_end}

{marker syntax}{...}
{title:Syntax}

{pstd}Fit the model{p_end}

{p 8 15 2}
{cmd:ipvar} {it:depvars} [{help if}] [{help in}]{cmd:,} {opt lags(#)} [{it:options}]{p_end}

{pstd}Fit the model and compute conditional IRFs{p_end}

{p 8 15 2}
{cmd:ipvar} {it:depvars} [{help if}] [{help in}]{cmd:,} {opt lags(#)}
{opt inter:act(varlist)} {opt imp:ulse(varname)} {opt resp:onse(varname)}
[{it:options}]{p_end}

{pstd}Redisplay the current estimates{p_end}

{p 8 15 2}
{cmd:ipvar} [{cmd:,} {opt nodisplay}]{p_end}

{pstd}
{it:depvars} specifies at least two numeric variables in recursive order.
Declare both the panel and time variables with {helpb xtset} before
estimation.  Unbalanced panels and gaps are allowed.  {cmd:ipvar} requires
Stata 19 or later.{p_end}

{synoptset 25 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Model}
{p2coldent:* {opt lags(#)}}include lags 1 through {it:#} of each variable{p_end}
{synopt:{opt inter:act(varlist)}}allow slopes to vary with {it:varlist}{p_end}
{synopt:{opt zcontrol}}include the interaction variables additively{p_end}
{synopt:{opt hominterc(#)}}omit {cmd:zcontrol} terms in the first {it:#} equations{p_end}
{synopt:{opt exog(varlist)}}add other exogenous regressors{p_end}
{synopt:{opt fe}}include panel fixed effects (default){p_end}
{synopt:{opt nofe}}fit pooled OLS with a common intercept{p_end}
{synopt:{opt restrict(matname)}}impose zero restrictions on selected slopes{p_end}
{syntab:Impulse and response}
{synopt:{opt imp:ulse(varname)}}identify the variable receiving the shock{p_end}
{synopt:{opt resp:onse(varname)}}identify the variable whose response is traced{p_end}
{synopt:{opt hor:izon(#)}}compute responses through period {it:#} (default 20){p_end}
{synopt:{opt shock:size(#)}}set the size and sign of the shock (default 1){p_end}
{synopt:{opt stdshock}}measure the shock in standard deviations{p_end}
{synopt:{opt cum:ulative}}report cumulative responses{p_end}
{syntab:Scenarios}
{synopt:{opt cond:ition(varname)}}select which interaction variable to vary{p_end}
{synopt:{cmdab:per:centiles}{cmd:(}{it:# #}{cmd:)}}set scenario percentiles (default 20 and 80){p_end}
{synopt:{cmdab:at}{cmd:(}{it:# #}{cmd:)}}set scenario values in the variable's own units{p_end}
{synopt:{opt scen:arios(matname)}}specify two {help ipvar##ex_scen:combinations of values}{p_end}
{syntab:Bootstrap}
{synopt:{opt boot:strap(method)}}choose a {help ipvar##bootstrap:bootstrap method} (default {cmd:parametric}){p_end}
{synopt:{opt block:length(#)}}set the bandwidth for {cmd:bootstrap(blockwild)}{p_end}
{synopt:{opt ref:it(estimator)}}choose the bootstrap estimator (default {cmd:auto}){p_end}
{synopt:{opt bias:correct(method)}}correct slopes used for IRFs (default {cmd:none}){p_end}
{synopt:{opt reps(#)}}set the number of attempts (default 1,000){p_end}
{synopt:{opt seed(#)}}set the random-number seed{p_end}
{synopt:{opt stableonly}}exclude draws unstable in either scenario{p_end}
{syntab:Confidence intervals}
{synopt:{opt city:pe(rule)}}choose the {help ipvar##citype:interval construction rule}{p_end}
{synopt:{opt l:evel(#)}}set the IRF confidence level (default 95){p_end}
{synopt:{opt cen:ter(statistic)}}select the reported IRF point estimates{p_end}
{syntab:Reporting and graphs}
{synopt:{opt nodisplay}}suppress the coefficient table{p_end}
{synopt:{opt mode(layout)}}choose the panels to display (default {cmd:overlay}){p_end}
{synopt:{opt vertical}}stack graph panels (default){p_end}
{synopt:{opt horizontal}}place graph panels side by side{p_end}
{synopt:{opt plotfrom(#)}}set the first horizon shown (default 0){p_end}
{synopt:{opt name(name)}}name the graph in memory (default {cmd:ipvar_irf}){p_end}
{synopt:{opt nograph}}suppress the graph{p_end}
{syntab:Saving results}
{synopt:{opt saving(filename)}}save one observation per horizon{p_end}
{synopt:{opt drawsaving(filename)}}save each valid draw by horizon{p_end}
{synopt:{opt replace}}overwrite existing output datasets{p_end}
{synoptline}
{p2colreset}{...}

{p 4 6 2}* {cmd:lags()} is required.  Conditional IRFs also require
{cmd:interact()}, {cmd:impulse()}, and {cmd:response()}.{p_end}
{p 4 6 2}Only model options and {cmd:nodisplay} apply to estimation alone.
Replay displays the stored results without repeating the bootstrap, drawing
graphs, or saving files.{p_end}
{p 4 6 2}{cmd:interact()} and {cmd:exog()} allow {help tsvarlist:time-series operators}.
For {it:depvars}, generate any transformed variables before fitting the model.{p_end}

{marker options}{...}
{title:Options}

{pstd}
{help ipvar##model:Model}{space 3}{help ipvar##shock:Impulse and response}{space 3}{help ipvar##scenario:Scenarios}{space 3}{help ipvar##inference:Bootstrap}{break}
{help ipvar##intervals:Confidence intervals}{space 3}{help ipvar##graphs:Reporting and graphs}{space 3}{help ipvar##files:Saving results}{p_end}

{marker model}{...}
{dlgtab:Model}

{marker lags}{...}
{phang}
{opt lags(#)} specifies the number of consecutive lags in every equation.  Specify a
positive integer.  For example, {cmd:lags(2)} includes both the first and
second lags.  The time unit is the interval declared by {cmd:xtset}.{p_end}

{marker interact}{...}
{phang}
{opt inter:act(varlist)} specifies the interaction variables used to estimate the model.
With one interaction variable, {cmd:interact(Z)}, each unrestricted
contemporaneous or lagged slope has the form {it:b} + {it:d} × {it:Z}.
Use {cmd:interact(L.Z)} to make these slopes depend on the previous
period's value of {cmd:Z}.{p_end}

{pmore}
With several interaction variables, the slope depends on all of them.
For example, {cmd:interact(Z W)} gives
{it:b} + {it:d} × {it:Z} + {it:f} × {it:W}.
If the slope also depends on the product of {cmd:Z} and {cmd:W},
generate the product and list it as a third variable.  See {help ipvar##condition:condition()}
and {help ipvar##scenarios:scenarios()} for how to compare IRFs after
fitting this model.{p_end}

{pmore}
Omit {cmd:interact()} to fit a recursive panel VAR with constant slopes.
See {help ipvar##tables:Reading the coefficient table}.{p_end}

{marker zcontrol}{...}
{phang}
{opt zcontrol} adds each variable in {cmd:interact()} to the equations as a separate
regressor.  For example, {cmd:interact(Z)} includes {cmd:X1#Z} wherever
current {cmd:X1} is allowed.  Adding {cmd:zcontrol} also includes {cmd:Z}
itself, so the conditional intercept can change with {cmd:Z}.  With
{cmd:interact(L.Z)}, the added term is {cmd:L.Z}.{p_end}

{marker hominterc}{...}
{phang}
{opt hominterc(#)} suppresses the additive terms introduced by {cmd:zcontrol} in the first
{it:#} equations, in {it:depvars} order.  For example, with {cmd:X1 X2},
{cmd:zcontrol hominterc(1)} adds the conditioning variables only to the
{cmd:X2} equation.  Slope interactions and panel effects are unchanged.
The default is {cmd:hominterc(0)}.  Positive values require {cmd:zcontrol}
and cannot exceed the number of equations.{p_end}

{marker exog}{...}
{phang}
{opt exog(varlist)} adds the specified regressors to all equations with constant slopes.
For example, {cmd:exog(W L.W)} adds the current and lagged values of
{cmd:W}.  Specify each desired lag explicitly.  Avoid duplicating variables
already added by {cmd:zcontrol}.  The two common-grid bootstrap methods
do not allow {cmd:exog()}.{p_end}

{marker fe}{...}
{phang}
{opt fe} includes a separate intercept for each panel in each equation.
{cmd:ipvar} forms the products before subtracting panel means.  It absorbs
additive regressors with no within-panel variation.  A time-invariant
{cmd:Z} can still modify the slope of a time-varying regressor.{p_end}

{marker nofe}{...}
{phang}
{opt nofe} fits each equation by pooled OLS with one intercept shared by all panels.
Specify only one of {cmd:fe} and {cmd:nofe}.  To change only the estimator
used for bootstrap samples, see {help ipvar##refit:refit()}.{p_end}

{marker restrict}{...}
{phang}
{opt restrict(matname)} specifies a matrix of zeros and ones.  With {it:q} dependent variables
and {it:m} variables in {cmd:interact()}, use {it:q} rows and
{it:q}({it:m}+1) columns.  Rows identify equations.  Each dependent variable
has one block of columns, first its main effect and then its interactions
in the order specified.{p_end}

{pmore}
A 1 sets the corresponding slope to zero at every lag and at impact
where permitted.  A 0 leaves it free subject to the recursive ordering.
Restrictions leave additive regressors unchanged.  See
{help ipvar##ex_restrict:Example 4} for a two-equation matrix.{p_end}

{marker shock}{...}
{dlgtab:Impulse and response}

{marker impulse}{...}
{phang}
{opt imp:ulse(varname)} names the equation whose structural innovation is shocked.
Specify {cmd:impulse()} and {cmd:response()} together with
{cmd:interact()}.  Use the exact names from {it:depvars}.  The order in
{it:depvars} determines identification even if you change the shock.{p_end}

{marker response}{...}
{phang}
{opt resp:onse(varname)} selects one dependent variable.  It may be the variable in {cmd:impulse()}
for an own response.  Repeat the command for each additional pair.{p_end}

{marker horizon}{...}
{phang}
{opt hor:izon(#)} sets the last horizon to a nonnegative integer.  Horizon 0 is the period
of the shock.  {cmd:horizon(10)} returns 11 rows, and {cmd:horizon(0)}
returns the impact response alone.{p_end}

{marker shocksize}{...}
{phang}
{opt shock:size(#)} sets the immediate change in the impulse variable, in its own units.
The same normalization applies in both scenarios and in each replication.
For a rate measured in percentage points, {cmd:shocksize(.25)} represents
a 25-basis-point increase.  The value must be finite and nonzero.
A negative value reverses the direction of the shock.{p_end}

{marker stdshock}{...}
{phang}
{opt stdshock} expresses {cmd:shocksize()} in standard deviations of the structural
innovation in the impulse equation.  For example, {cmd:stdshock} alone
uses one estimated innovation standard deviation.  The scale is reestimated
in each replication.  This option is incompatible with {cmd:biascorrect(spj)}
and {cmd:citype(studentized)}.{p_end}

{marker cumulative}{...}
{phang}
{opt cum:ulative} sums the responses from impact through each horizon.  For example, the
entry for period 2 is the sum for periods 0, 1, and 2.  {cmd:ipvar} forms
this sum within each replication before computing intervals.  The sum
includes impact even with {cmd:plotfrom(1)}.{p_end}

{marker scenario}{...}
{dlgtab:Scenarios}

{pstd}
{bf:One interaction variable.}  With {cmd:interact(Z)}, {cmd:ipvar}
automatically compares responses at two values of {cmd:Z}.  By default,
these are the 20th and 80th percentiles of {cmd:Z} in the estimation
sample.  The difference at horizon {it:h} is{p_end}

{pmore}
Δ({it:h}) = IRF({it:h} | Z = P80) - IRF({it:h} | Z = P20).{p_end}

{pstd}
The labels {it:High} and {it:Low} describe the values of {cmd:Z}.
The difference is negative whenever the response is smaller at the
higher value of {cmd:Z}.  Use {help ipvar##percentiles:percentiles()}
to choose other percentiles or {help ipvar##at:at()} to specify values
in the units of {cmd:Z}.{p_end}

{pstd}
{bf:Several interaction variables.}  With {cmd:interact(Z W)}, the
model is estimated using both {cmd:Z} and {cmd:W}.  When computing
the IRFs, you can vary one of them with {cmd:condition()} or set values
for both with {cmd:scenarios()}.{p_end}

{marker condition}{...}
{phang}
{opt cond:ition(varname)} specifies which interaction variable takes two values in the IRF
comparison.  With just one variable, {cmd:interact(Z)} is sufficient.
You can omit {cmd:condition(Z)}.{p_end}

{p2colset 9 31 33 2}{...}
{p2col:{it:With interact(Z W)}}{it:Comparison at the default percentiles}{p_end}
{p2line}
{p2col:{cmd:condition(Z)}}IRFs at the 20th and 80th percentiles of Z, with W at its median.  This is the default.{p_end}
{p2col:{cmd:condition(W)}}IRFs at the 20th and 80th percentiles of W, with Z at its median.{p_end}
{p2line}
{p2colreset}{...}

{pmore}
If you omit {cmd:condition()}, {cmd:ipvar} uses the first variable
listed in {cmd:interact()}.  Each remaining variable stays at its own
estimation-sample median for both IRFs.  To change several values
together, use {help ipvar##scenarios:scenarios()}.{p_end}

{pmore}
For lagged variables, use the same notation as in {cmd:interact()}.
For example, with {cmd:interact(W L.Z)}, specify {cmd:condition(L.Z)}
to compare two values of lagged {cmd:Z}.  The shorter {cmd:condition(Z)}
also works here because only one term refers to {cmd:Z}.{p_end}

{marker percentiles}{...}
{phang}
{cmdab:per:centiles}{cmd:(}{it:# #}{cmd:)} specifies two percentiles of the distribution of the selected interaction variable.
Enter two numbers in nondecreasing order from 0 to 100.  The endpoints
select the minimum and maximum.  With {cmd:interact(Z) percentiles(25 75)},
the difference at each horizon is the IRF at the upper quartile of
{cmd:Z} minus the IRF at its lower quartile.{p_end}

{pmore}
The calculation uses the actual values in {cmd:e(sample)} before demeaning.
Each observation has equal weight, so longer panels contribute more values.
With {cmd:interact(L.Z)}, the percentiles refer to the lagged values on
retained equation dates.  Ties can give identical scenarios and a zero
difference.  See {help ipvar##ex_lag:Example 2}.{p_end}

{marker at}{...}
{phang}
{cmdab:at}{cmd:(}{it:# #}{cmd:)} specifies two finite values in nondecreasing order.  For example,
{cmd:interact(Z) at(0 1)} compares the response at {cmd:Z} = 1 with
the response at {cmd:Z} = 0.  Their difference is
IRF({it:h} | Z = 1) - IRF({it:h} | Z = 0).
With several variables, {cmd:at()} applies to the variable selected
by {cmd:condition()} or, by default, the first one in {cmd:interact()}.
Specify either {cmd:at()} or {cmd:percentiles()}.{p_end}

{marker scenarios}{...}
{phang}
{opt scen:arios(matname)} specifies the values of all interaction variables for each IRF.
Use this option to change several variables together or to hold a
variable at a value other than its median.  The matrix must have two
rows and one column per variable in {cmd:interact()}, in the same order.{p_end}

{pmore}
With {cmd:interact(Z W)}, a matrix with rows (-0.5, 0) and (0.5, 1)
compares two combinations of {cmd:Z} and {cmd:W}.  At horizon {it:h},
the difference is{p_end}

{pmore}
IRF({it:h} | Z = 0.5, W = 1) - IRF({it:h} | Z = -0.5, W = 0).{p_end}

{pmore}
Row 1 defines the reference combination.  Row 2 defines the alternative.
Use finite values and check that each combination is plausible.  If the
model includes {cmd:Z} and its square, enter consistent values in each row.
{cmd:ipvar} warns about values outside individual sample ranges.
Do not combine {cmd:scenarios()} with {cmd:condition()}, {cmd:at()},
or {cmd:percentiles()}.  See {help ipvar##ex_scen:Example 3}.{p_end}

{pstd}
For all these options, the conditioning values stay fixed over the IRF
horizon and across bootstrap replications.  Type
{cmd:matrix list e(irf_scenarios)} to see the values used for each IRF.{p_end}

{marker inference}{...}
{dlgtab:Bootstrap}

{marker bootstrap}{...}
{phang}
{opt boot:strap(method)} selects how to generate artificial samples for IRF inference.  Each
replication evaluates both scenarios using the same fitted coefficients.
Choose a method according to how innovations may be related across panels
and over time.  The default is {cmd:bootstrap(parametric)}.{p_end}

{pmore}
The first seven methods simulate each consecutive run of usable dates
from its observed lag history.  They retain the fitted intercepts, additive
terms, and observed paths of the conditioning variables.  Each wild
multiplier applies to all equations of the corresponding observation.{p_end}

{p2colset 9 26 28 2}{...}
{p2col:{it:Recursive method}}{it:How innovations are generated}{p_end}
{p2line}
{p2col:{cmd:parametric}}Draw independent normal innovations with the estimated structural variances.{p_end}
{p2col:{cmd:residual}}Sample centered vectors of structural residuals with replacement.{p_end}
{p2col:{cmd:wild}}Multiply each residual vector by an independent standard normal weight.{p_end}
{p2col:{cmd:wildrademacher}}Use a weight of -1 or 1 with equal probability for each residual vector.{p_end}
{p2col:{cmd:clusterwild}}Use one standard normal weight per panel, shared across dates.  Requires at least two panels.{p_end}
{p2col:{cmd:timewild}}Use one standard normal weight per date, shared across panels.  Requires at least two dates.{p_end}
{p2col:{cmd:blockwild}}Use a common Gaussian weight across panels and correlated weights across dates.  Specify {help ipvar##blocklength:blocklength()}.{p_end}
{p2line}
{p2colreset}{...}

{pmore}
For example, {cmd:bootstrap(clusterwild)} keeps all dates of a panel
together.  If panels share a disturbance on a given date, consider
{cmd:bootstrap(timewild)}.  If common disturbances also persist across
nearby dates, consider {cmd:bootstrap(blockwild)}.  Few independent panels
or dates can make the corresponding inference unreliable.{p_end}

{p2colset 9 26 28 2}{...}
{p2col:{it:Grid method}}{it:How innovations are generated}{p_end}
{p2line}
{p2col:{cmd:grid_gaussian}}Generate a new pool of {it:N} normal vectors in each replication, then resample whole vectors with replacement.{p_end}
{p2col:{cmd:grid_residual}}Resample whole vectors of fitted structural residuals with replacement.{p_end}
{p2line}
{p2colreset}{...}

{pmore}
The grid methods simulate all panels on a common calendar, including
dates inside gaps.  They fill missing conditioning values from the nearest
available date for simulation only and omit additive terms when generating
the paths.  They refit on the original estimation dates.  Both default to
{cmd:refit(pooled)} and {cmd:citype(percentile)}.  Neither supports
{cmd:exog()}, {cmd:biascorrect(spj)}, or {cmd:citype(studentized)}.
See {help ipvar##grid:Simulation on a common calendar}.{p_end}

{marker blocklength}{...}
{phang}
{opt block:length(#)} specifies the length of the moving sum used to construct the weights.
It is required for {cmd:bootstrap(blockwild)}.  Specify an integer from
1 through the inclusive calendar span in {cmd:xtset} units.  With
quarterly data, {cmd:blocklength(4)} links dates up to three quarters
apart.  Gaps count as elapsed periods.  A length of 1 gives the same weights as
{cmd:bootstrap(timewild)} for a given seed.  Omit this option for other methods.{p_end}

{marker refit}{...}
{phang}
{opt ref:it(estimator)} selects the estimator applied to each simulated sample.  It leaves
the original fit and the generation of artificial data unchanged.{p_end}

{p2colset 9 26 28 2}{...}
{p2col:{it:Estimator}}{it:Model fitted in each replication}{p_end}
{p2line}
{p2col:{cmd:auto}}Match the original estimator for recursive methods.  Use pooled OLS for the two grid methods.{p_end}
{p2col:{cmd:fe}}Include panel fixed effects.  Requires fixed effects in the original model.{p_end}
{p2col:{cmd:pooled}}Use pooled OLS with a common intercept.{p_end}
{p2line}
{p2colreset}{...}

{pmore}
If the original fit includes panel effects and you want to keep them in
a grid refit, specify {cmd:refit(fe)}.  {cmd:e(irf_refit)} records the
estimator actually used.  {cmd:e(irf_refit_mismatch)} equals 1 when the
bootstrap estimator differs from the original estimator.{p_end}

{marker biascorrect}{...}
{phang}
{opt bias:correct(method)} specifies {cmd:none} or {cmd:spj}.  {cmd:biascorrect(spj)} applies a
split-panel jackknife to reduce dynamic fixed-effects bias in the slopes
used to compute the IRFs.  It can increase variability.  The coefficient
table and {cmd:e(b)} continue to report the original OLS estimates.{p_end}

{pmore}
Use panel fixed effects in both stages, a recursive bootstrap method,
and a shock in the units of the impulse variable.  Each panel needs at least
four usable observations, and each half must identify the same regressors.
Omit {cmd:stdshock} and {cmd:citype(studentized)}.  See
{help ipvar##spj:Split-panel jackknife}.{p_end}

{marker reps}{...}
{phang}
{opt reps(#)} specifies a nonnegative integer.  {cmd:reps(0)} returns the original-sample
responses without resampling.  The confidence limits and bootstrap means
are then missing.  Omit {cmd:drawsaving()}, {cmd:citype(basic)}, and
{cmd:citype(studentized)} in that case.{p_end}

{pmore}
Failed or excluded attempts are not replaced.  Check {cmd:e(irf_valid)}
against {cmd:e(irf_reps)}.  For example, 990 valid draws out of 1,000
attempts means all three sets of intervals use the same 990 draws.{p_end}

{marker seed}{...}
{phang}
{opt seed(#)} sets Stata's random-number seed before resampling.  Specify an integer
accepted by {helpb set seed}, such as {cmd:seed(1430)}.  Omitting this
option or specifying {cmd:seed(-1)} continues the current random stream.{p_end}

{marker stableonly}{...}
{phang}
{opt stableonly} discards a replication if the largest absolute eigenvalue of the companion
matrix is at least 1 for either scenario.  By default, finite unstable
responses are retained if all other calculations succeed.  With
{cmd:stableonly}, inference is conditional on stability in both scenarios.{p_end}

{pmore}
{cmd:e(irf_unstable)} counts unstable attempts even when they are retained.
Use {cmd:e(irf_excluded)} for the total number discarded.  Check the
original model separately using {cmd:e(irf_rho_low)} and
{cmd:e(irf_rho_high)}.  Stability at two values need not extend to other
values of the conditioning variables.{p_end}

{marker intervals}{...}
{dlgtab:Confidence intervals}

{marker citype}{...}
{phang}
{opt city:pe(rule)} determines how the confidence limits are calculated at each horizon.
The default is {cmd:citype(stata)} for recursive methods and
{cmd:citype(percentile)} for the two grid methods.{p_end}

{p2colset 9 26 28 2}{...}
{p2col:{it:Rule}}{it:Pointwise confidence interval}{p_end}
{p2line}
{p2col:{cmd:stata}}Equal tails using empirical quantiles with Stata's default percentile convention.{p_end}
{p2col:{cmd:percentile}}Equal tails using linear interpolation between midpoint ranks.{p_end}
{p2col:{cmd:shortest}}Narrowest interval on a grid of interpolated percentiles spaced 0.1 percentage point apart.{p_end}
{p2col:{cmd:basic}}Reflect the equal-tailed interpolated limits around the original-sample estimate.{p_end}
{p2col:{cmd:studentized}}Use bootstrap t statistics and delta-method standard errors for the IRFs.{p_end}
{p2line}
{p2colreset}{...}

{pmore}
{cmd:shortest} requires {cmd:level()} in increments of 0.1.
{cmd:basic} and {cmd:studentized} require positive {cmd:reps()}.
For {cmd:studentized}, use a recursive method, the same estimator in both
stages, and neither {cmd:stdshock} nor {cmd:biascorrect(spj)}.
See {help ipvar##ci_math:Interval calculations}.{p_end}

{marker level}{...}
{phang}
{opt l:evel(#)} specifies a percentage strictly between 0 and 100.  For example,
{cmd:percentiles(20 80) level(90)} evaluates the responses at the 20th and
80th percentiles of the conditioning variable.  With {cmd:citype(stata)}, a 90%
interval uses the 5th and 95th percentiles of the bootstrap distribution.
{cmd:level()} applies only to IRF inference.  The coefficient table uses
Stata's current confidence level.{p_end}

{marker center}{...}
{phang}
{opt cen:ter(statistic)} selects the curves shown in the graph and the central values in
{cmd:e(irf_table)} and {cmd:saving()}.  It leaves the confidence limits
unchanged.{p_end}

{p2colset 9 26 28 2}{...}
{p2col:{it:Statistic}}{it:Value reported at each horizon}{p_end}
{p2line}
{p2col:{cmd:mean}}Mean across valid replications.  Default for {cmd:stata}, {cmd:percentile}, and {cmd:shortest} with positive {cmd:reps()}.{p_end}
{p2col:{cmd:median}}Median across valid replications, computed separately for each response and their paired difference.{p_end}
{p2col:{cmd:original}}Estimate from the original sample, including the requested bias correction.  Default for {cmd:basic} and {cmd:studentized} and always used with {cmd:reps(0)}.{p_end}
{p2line}
{p2colreset}{...}

{pmore}
To add intervals while retaining the point estimates obtained with
{cmd:reps(0)}, specify {cmd:center(original)}.  With {cmd:center(median)},
the median of the paired differences may differ from the difference
between the two median responses.{p_end}

{marker graphs}{...}
{dlgtab:Reporting and graphs}

{marker nodisplay}{...}
{phang}
{opt nodisplay} suppresses the coefficient table during estimation or replay.  The model
summary and any IRF diagnostics remain visible.{p_end}

{marker mode}{...}
{phang}
{opt mode(layout)} selects the contents of the graph.  {cmd:mode(overlay)} draws the two
responses together and their difference in a second panel.
With the default percentiles, {cmd:mode(separate)} shows the IRF at
the 80th percentile of the selected interaction variable, the IRF at
its 20th percentile, and their difference in separate panels.
With {cmd:scenarios(S)}, the panels show the IRFs for rows 2 and 1 of
{cmd:S}, followed by their difference.  {cmd:mode(difference)} shows
only the difference.{p_end}

{marker vertical}{...}
{phang}
{opt vertical} arranges panels from top to bottom.  The default graph places the
legend for the two responses under the first panel.{p_end}

{marker horizontal}{...}
{phang}
{opt horizontal} arranges panels from left to right.  Specify only one of {cmd:vertical}
and {cmd:horizontal}.{p_end}

{marker plotfrom}{...}
{phang}
{opt plotfrom(#)} sets the first visible horizon to an integer from 0 through
{cmd:horizon()}.  For instance, {cmd:horizon(10) plotfrom(1)}
plots periods 1 through 10.  Both the stored results and the saved
datasets still start at 0.{p_end}

{marker name}{...}
{phang}
{opt name(name)} assigns a name to the graph in memory.  An existing graph of that name
is replaced automatically.  Use {helpb graph save} or
{helpb graph export} to write the graph to disk.{p_end}

{marker nograph}{...}
{phang}
{opt nograph} suppresses graph creation.  The IRFs, their diagnostics, and requested
data files remain available.  To suppress both the coefficient table
and the graph, specify {cmd:nodisplay nograph}.{p_end}

{marker files}{...}
{dlgtab:Saving results}

{marker saving}{...}
{phang}
{opt saving(filename)} saves the contents of {help ipvar##irf_table:e(irf_table)} as a Stata
dataset with one observation for each horizon from 0 through
{cmd:horizon()}.  This file contains the reported responses and limits.{p_end}

{marker drawsaving}{...}
{phang}
{opt drawsaving(filename)} saves one observation per valid replication and horizon.  The variables
are {cmd:draw}, {cmd:horizon}, {cmd:low}, {cmd:high}, {cmd:difference},
and {cmd:attempt}.  {cmd:draw} numbers the successful replications
consecutively.  {cmd:attempt} records the original attempt number,
including gaps left by discarded replications.{p_end}

{pmore}
{cmd:citype(studentized)} adds {cmd:se_low}, {cmd:se_high}, and
{cmd:se_difference}.  {cmd:drawsaving()} requires positive {cmd:reps()}.
See {help ipvar##ex_save:Example 7}.{p_end}

{marker replace}{...}
{phang}
{opt replace} permits overwriting the files named in {cmd:saving()} and
{cmd:drawsaving()}.  Specify different filenames when using both options.
Enclose filenames containing spaces in double quotes.{p_end}

{marker remarks}{...}
{title:Remarks and examples}

{pstd}
{help ipvar##sample:Model and estimation sample}{break}
{help ipvar##tables:Reading the coefficient table}{break}
{help ipvar##examples:Examples with the supplied dataset}{break}
{help ipvar##methods:Methods and formulas}{p_end}

{marker sample}{...}
{pstd}{bf:Model and estimation sample}{p_end}

{pstd}
The order in {it:depvars} is a restriction on contemporaneous effects.
With {cmd:ipvar X1 X2, lags(2) interact(Z)}, current {cmd:X1} enters the
{cmd:X2} equation.  Current {cmd:X2} cannot enter the {cmd:X1} equation.
A shock to {cmd:X2} therefore has zero effect on {cmd:X1} at impact.  Both
variables can respond to either shock in later periods through the lags.
Choose this order on substantive grounds.{p_end}

{pstd}
{cmd:ipvar} uses one sample for all equations.  An observation must have
complete values for the dependent variables, all required lags, the
interaction variables, and any controls.  A missing period breaks a lag
sequence.  {cmd:if} and {cmd:in} select the dates of the equations, so
observations before the selected period can still supply lagged values.
Use {cmd:count if e(sample)} to check the number of observations.{p_end}

{pstd}
After absorbing any constant additive controls with fixed effects,
each equation must have full column rank and positive residual degrees of
freedom.  If a slope is unidentified, check the variation of the regressors
and any redundant interactions before imposing a restriction.{p_end}

{marker tables}{...}
{pstd}{bf:Reading the coefficient table}{p_end}

{pstd}
Suppose you fit the following model.{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol exog(W)}{p_end}

{pstd}
In the {cmd:X2} equation, the printed terms and their coefficient names
in {cmd:e(b)} have the following interpretation.{p_end}

{p2colset 5 27 29 2}{...}
{p2col:{it:Term and stored name}}{it:Interpretation}{p_end}
{p2line}
{p2col:{cmd:X1}     ({cmd:C1})}Contemporaneous slope of X1 at Z = 0{p_end}
{p2col:{cmd:X1#Z}   ({cmd:C1_z1})}Change in that slope for a one-unit increase in Z{p_end}
{p2col:{cmd:L.X1}   ({cmd:L1_y1})}Slope on the first lag of X1 at Z = 0{p_end}
{p2col:{cmd:L.X1#Z} ({cmd:L1_y1_z1})}First lag of X1 multiplied by current Z{p_end}
{p2col:{cmd:L2.X2}  ({cmd:L2_y2})}Slope on the second lag of X2 at Z = 0{p_end}
{p2col:{cmd:Z}      ({cmd:z1_level})}Additive effect included by {cmd:zcontrol}{p_end}
{p2col:{cmd:W}      ({cmd:x1})}Additive control specified in {cmd:exog()}{p_end}
{p2line}
{p2colreset}{...}

{pstd}
The symbol {cmd:#} denotes multiplication.  For example, {cmd:L.X1#Z}
uses current {cmd:Z}, whereas {cmd:L.X1#L.Z} uses its first lag.
The numbers in the stored names refer to the order in {it:depvars},
{cmd:interact()}, and {cmd:exog()}.  To evaluate the contemporaneous
slope of {cmd:X1} at {cmd:Z} = 0.5, type{p_end}
{phang2}{cmd:. display _b[X2:C1] + .5*_b[X2:C1_z1]}{p_end}

{marker examples}{...}
{pstd}{bf:Examples with the supplied dataset}{p_end}

{pstd}
The distribution archive includes {cmd:synthetic_ipvar.dta}.  To follow
the examples, start with an empty frame and set the working directory to
the unzipped folder.  Load and declare the data once.{p_end}
{phang2}{cmd:. use synthetic_ipvar.dta}{p_end}
{phang2}{cmd:. xtset id time}{p_end}

{pmore}
{help ipvar##ex_impact:1. Interpret the impact response}{break}
{help ipvar##ex_lag:2. Check percentiles in a subsample}{break}
{help ipvar##ex_scen:3. Compare responses with two interaction variables}{break}
{help ipvar##ex_restrict:4. Restrict an interaction in one equation}{break}
{help ipvar##ex_diff:5. Read the interval for the difference}{break}
{help ipvar##ex_grid:6. Refit a model on a common calendar}{break}
{help ipvar##ex_save:7. Save a summary and individual replications}{p_end}

{marker ex_impact}{...}
{pstd}{it:Example 1. Interpret the impact response}{p_end}

{pstd}
Fit the two-equation model and compare a unit shock at two fixed
values of {cmd:Z}.  Use {cmd:reps(0)} to examine the original estimates.{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol impulse(X1) response(X2) at(-.5 .5) horizon(10) reps(0)}{p_end}
{phang2}{cmd:. matrix list e(irf_original)}{p_end}

{pstd}
The estimation sample contains 1,279 observations from 16 panels.
In the {cmd:X2} equation, the coefficients on {cmd:X1} and {cmd:X1#Z}
are approximately 0.159369 and 0.015028.  In this two-variable ordering,
the impact response is their linear combination at the chosen value of
{cmd:Z}.{p_end}

{p2colset 9 29 31 2}{...}
{p2col:{it:Scenario}}{it:Response of X2 at horizon 0}{p_end}
{p2line}
{p2col:Z = -0.5}0.159369 - 0.5 × 0.015028 = 0.151855{p_end}
{p2col:Z = 0.5}0.159369 + 0.5 × 0.015028 = 0.166883{p_end}
{p2col:Difference}0.166883 - 0.151855 = 0.015028{p_end}
{p2line}
{p2colreset}{...}

{pstd}
The impact difference equals the interaction coefficient here because
the two values of {cmd:Z} differ by exactly one unit.  At later horizons,
the lag coefficients also contribute.  To verify the impact identity
using the unrounded estimates, type{p_end}
{phang2}{cmd:. matrix P = e(irf_original)}{p_end}
{phang2}{cmd:. display P[1,3] - _b[X2:C1_z1]}{p_end}

{pstd}
At horizon 7, the response is approximately 0.00215 at {cmd:Z} = -0.5
and -0.00080 at {cmd:Z} = 0.5.  The difference is now negative,
-0.00080 - 0.00215 = -0.00295.  The values of {cmd:Z} stay fixed
even when the two response curves cross.  Row 8 records horizon 7.{p_end}
{phang2}{cmd:. display P[8,2] - P[8,1]}{p_end}

{marker ex_lag}{...}
{pstd}{it:Example 2. Check percentiles in a subsample}{p_end}

{pstd}
Start at period 25 and condition on the preceding value of {cmd:Z}.
Compare the selected levels with percentiles computed on the same
991 observations.{p_end}
{phang2}{cmd:. ipvar X1 X2 if time>=25, lags(2) interact(L.Z) zcontrol impulse(X1) response(X2) reps(0) nograph}{p_end}
{phang2}{cmd:. matrix list e(irf_scenarios)}{p_end}
{phang2}{cmd:. generate double Zlag = L.Z if e(sample)}{p_end}
{phang2}{cmd:. _pctile Zlag if e(sample), p(20 80)}{p_end}
{phang2}{cmd:. display r(r1) "   " r(r2)}{p_end}

{pstd}
The selected values are approximately -0.31910 and 0.46557.
To keep these values fixed in another sample, specify them in
{cmd:at()} using the desired precision.{p_end}

{marker ex_scen}{...}
{pstd}{it:Example 3. Compare responses with two interaction variables}{p_end}

{pstd}
Allow slopes to depend on both {cmd:Z} and {cmd:W}.  To compare the
responses at the 20th and 80th percentiles of {cmd:W} while holding
{cmd:Z} at its median, specify {cmd:condition(W)}.{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z W) zcontrol impulse(X1) response(X2) condition(W) reps(0)}{p_end}
{phang2}{cmd:. matrix list e(irf_scenarios)}{p_end}
{phang2}{cmd:. matrix list e(irf_original)}{p_end}

{pstd}
In {cmd:e(irf_scenarios)}, the column for {cmd:Z} contains its median,
0.0572, in both rows.  The column for {cmd:W} contains its 20th percentile
(-0.7640) and its 80th percentile (0.8501).  The impact response is
0.160085 at the 20th percentile of {cmd:W} and 0.128156 at its 80th
percentile.  The difference is 0.128156 - 0.160085 = -0.031929.{p_end}

{pstd}
Now compare two combinations in which both variables change.  The
columns of {cmd:S} follow the order in {cmd:interact(Z W)}.{p_end}
{phang2}{cmd:. matrix S = (-.5,0 \ .5,1)}{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z W) zcontrol impulse(X1) response(X2) scenarios(S) reps(0)}{p_end}
{phang2}{cmd:. matrix list e(irf_scenarios)}{p_end}
{phang2}{cmd:. matrix list e(irf_original)}{p_end}

{pstd}
The impact response is 0.136900 at ({cmd:Z}, {cmd:W}) = (-0.5, 0) and
0.131603 at (0.5, 1).  The difference of -0.005297 reflects
the joint change in {cmd:Z} and {cmd:W}.  To isolate the comparison
for {cmd:Z} at {cmd:W} = 0, use {cmd:matrix S = (-.5,0 \ .5,0)} and
repeat the command with {cmd:scenarios(S)}.{p_end}

{marker ex_restrict}{...}
{pstd}{it:Example 4. Restrict an interaction in one equation}{p_end}

{pstd}
The four columns of {cmd:R} refer to {cmd:X1}, {cmd:X1#Z}, {cmd:X2},
and {cmd:X2#Z}.  Set entry (2,2) to 1 to remove {cmd:X1#Z},
{cmd:L.X1#Z}, and {cmd:L2.X1#Z} from the second equation.  The main
effects of {cmd:X1} and its lags remain in that equation.{p_end}
{phang2}{cmd:. matrix R = (0,0,0,0 \ 0,1,0,0)}{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol restrict(R)}{p_end}

{marker ex_diff}{...}
{pstd}{it:Example 5. Read the interval for the difference}{p_end}

{pstd}
Use weights shared across panels and correlated across adjacent dates.
Keep the original point estimates from example 1 and plot only the
difference with pointwise 90% intervals.{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol impulse(X1) response(X2) at(-.5 .5) horizon(10) bootstrap(blockwild) blocklength(4) reps(999) seed(1430) center(original) level(90) mode(difference)}{p_end}
{phang2}{cmd:. matrix T = e(irf_table)}{p_end}
{phang2}{cmd:. display T[5,8] "   " T[5,9] "   " T[5,10]}{p_end}

{pstd}
Row 5 corresponds to horizon 4.  The first value is the difference
(approximately 0.01360), followed by its lower and upper confidence limits.
To assess whether the two responses differ at this horizon, check whether
this interval contains zero.  Overlap of the separate response intervals
does not answer that question.{p_end}

{marker ex_grid}{...}
{pstd}{it:Example 6. Refit a model on a common calendar}{p_end}

{pstd}
Draw fitted residual vectors on the common calendar.  Retain panel
effects when refitting, display three panels side by side, and begin the
graph at period 1.{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol impulse(X1) response(X2) bootstrap(grid_residual) refit(fe) seed(1430) mode(separate) horizontal plotfrom(1)}{p_end}

{pstd}
To resample normal innovations on the same calendar, change only
{cmd:bootstrap(grid_residual)} to {cmd:bootstrap(grid_gaussian)}.{p_end}

{marker ex_save}{...}
{pstd}{it:Example 7. Save a summary and individual replications}{p_end}

{pstd}
Save the results without drawing a graph.  Choose two unused filenames
in the working directory.{p_end}
{phang2}{cmd:. ipvar X1 X2, lags(2) interact(Z) zcontrol impulse(X1) response(X2) horizon(10) bootstrap(wild) reps(999) seed(1430) nograph saving(irf_table.dta) drawsaving(irf_draws.dta)}{p_end}
{phang2}{cmd:. display e(irf_valid) " / " e(irf_reps)}{p_end}
{phang2}{cmd:. describe using irf_draws.dta}{p_end}

{pstd}
The summary has 11 rows.  The replication file has 11 rows for each
valid draw.  In that file, {cmd:attempt} and {cmd:horizon} together
identify an observation.{p_end}

{marker methods}{...}
{title:Methods and formulas}

{pstd}{bf:Conditional impulse responses}{p_end}

{pstd}
Let {it:y} denote the ordered vector of dependent variables and {it:z} the
variables in {cmd:interact()}.  For a given panel, write the system as{p_end}

{pmore}
[I - C(z)] y(t) = a + G w(t) + Σ B_j(z) y(t-j) + u(t){p_end}

{pstd}
The sum runs from lag 1 to lag {it:p}.  The intercept {it:a} is specific to
the panel under {cmd:fe}.  The vector {it:w} contains the additive controls.
The matrix C is strictly lower triangular.  Each free element of C and
the lag matrices B_j is a constant plus a linear combination of the
elements of {it:z}.  For an empirical application of this specification,
see {help ipvar##towbin2013:Towbin and Weber (2013)}.{p_end}

{pstd}
At a fixed value of {it:z}, let A = I - C(z).  The impact vector for a
unit shock to equation {it:k} is column {it:k} of the inverse of A.
{cmd:stdshock} scales it by the estimated innovation standard deviation
for that equation.  {cmd:shocksize()} multiplies the resulting vector.
Later responses follow the reduced-form lag matrices A^(-1) B_j(z).
The spectral radius reported for each scenario is the largest modulus
of the eigenvalues of its companion matrix.{p_end}

{marker grid}{...}
{pstd}{bf:Simulation on a common calendar}{p_end}

{pstd}
Each grid simulation starts from the first complete lag block of each
panel.  With fixed effects, the initial lag terms and their interaction
products are demeaned column by column.  {cmd:grid_gaussian} forms a new
pool of independent normal innovations using the sample standard deviation
of each equation's residuals with divisor {it:N}-1.  {cmd:grid_residual}
uses the actual residual vectors.  Both sample vectors from the pool
with replacement.  Only the original usable dates and their simulated
lags enter the refit.{p_end}

{marker spj}{...}
{pstd}{bf:Split-panel jackknife}{p_end}

{pstd}
{cmd:biascorrect(spj)} splits each panel's usable observations in
chronological order.  For an odd number of observations the second
half receives the extra observation.  Each half retains the lag history
available at its start.  Let B denote the full-sample coefficients and
B1 and B2 the estimates from the two halves.  Following the split-panel
logic of {help ipvar##dhaene2015:Dhaene and Jochmans (2015)}, the
coefficient matrix for the IRFs is{p_end}

{pmore}B_spj = 2B - (B1 + B2)/2{p_end}

{pstd}
The corrected slopes, reestimated intercepts, and resulting residuals
generate the bootstrap samples.  Each replication repeats the correction.
Compare {cmd:e(irf_original)} and {cmd:e(irf_uncorrected)} to assess its
effect.  Very short or uneven panel lengths can limit the bias reduction.{p_end}

{marker ci_math}{...}
{pstd}{bf:Interval calculations}{p_end}

{pstd}
At each horizon, {cmd:ipvar} computes the difference between the two
conditional IRFs within each valid bootstrap replication, using the
{help ipvar##scenario:scenario order} specified for the original sample.
Confidence limits for this contrast use the paired differences and the
selected {cmd:citype()} rule.  Subtracting the limits for the two
individual responses would ignore their dependence.  All intervals are pointwise.
They do not give simultaneous coverage across horizons.{p_end}

{phang}
{it:Quantiles.}  For percentile rank {it:r} among {it:n} sorted values,
let {it:k} = {it:n} × {it:r}/100.  The empirical rule uses the observation at
the next higher integer when {it:k} is noninteger and averages observations
{it:k} and {it:k}+1 for an interior integer.  The midpoint rule interpolates
at {it:k}+0.5.  Both rules use the nearest endpoint outside ranks 1 to
{it:n}.  Scenario percentiles and medians always use the empirical rule.{p_end}

{phang}
{it:Shortest and basic intervals.}  The shortest interval uses the first
minimum width found as the lower percentile increases from zero.  For
the basic interval, let L and U be the equal-tailed midpoint limits and
b the original estimate.  The limits are 2b - U and 2b - L.{p_end}

{phang}
{it:Studentized intervals.}  Each bootstrap statistic is the difference
between a replication and the original estimate divided by the replication's
standard error.  {cmd:ipvar} inverts the midpoint quantiles of these
statistics using the original standard error.  A zero standard error gives
a point interval only when the statistic is unchanged and the replication's
standard error is also zero, up to numerical tolerance.{p_end}

{pmore}
The delta method uses scores stacked across equations.  The covariance
estimator is panel CR0 for {cmd:clusterwild}, calendar CR0 for
{cmd:timewild}, calendar Bartlett HAC0 for {cmd:blockwild}, and HC0 for
the other supported methods.  The block weights have correlation
max(1 - |k|/L, 0) at distance {it:k} for block length {it:L}.  See
{help ipvar##shao2010:Shao (2010)} for the dependent wild bootstrap.
The conventional covariance matrix {cmd:e(V)} remains unchanged.{p_end}

{marker compatibility}{...}
{pstd}{bf:Computational limits}{p_end}

{pstd}
{cmd:timewild} and {cmd:blockwild} require 2 or more distinct dates and
a calendar spanning at most 100,000 positions.  For studentized intervals,
each observation-by-score or date-by-score matrix is limited to 20 million
elements.  The score dimension is the number of equations times the number
of rows of {cmd:e(B_struct)}.  On the common grid, the number of panel-date
positions times ({it:q} × {it:p} + {it:m} + 1) cannot exceed 50 million,
where {it:q}, {it:p}, and {it:m} count equations, lags, and interaction
variables, respectively.{p_end}

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:ipvar} stores the following in {cmd:e()}.  Type {helpb ereturn:ereturn list}
to see the results available after a particular fit.{p_end}

{marker irf_table}{...}
{pstd}{bf:Reading e(irf_table)}{p_end}

{pstd}
After an IRF request, row {it:h}+1 corresponds to horizon {it:h}.
Columns 2, 5, and 8 contain the point estimates selected by {cmd:center()}.
The columns {cmd:low} and {cmd:high} refer to rows 1 and 2 of
{cmd:e(irf_scenarios)}, respectively.  The column {cmd:difference}
reports the paired contrast.  With {cmd:center(median)}, it is the
median of the differences computed within replications.
Each point estimate is followed by its lower and upper confidence limits.
{cmd:saving()} uses the same names and order.{p_end}

{p2colset 5 18 20 2}{...}
{p2col:{it:Columns}}{it:Names in e(irf_table)}{p_end}
{p2line}
{p2col:1}{cmd:horizon}{p_end}
{p2col:2, 3, 4}{cmd:low}  {cmd:low_lb}  {cmd:low_ub}{p_end}
{p2col:5, 6, 7}{cmd:high}  {cmd:high_lb}  {cmd:high_ub}{p_end}
{p2col:8, 9, 10}{cmd:difference}  {cmd:diff_lb}  {cmd:diff_ub}{p_end}
{p2line}
{p2colreset}{...}

{marker fit_results}{...}
{pstd}{bf:After estimation}{p_end}

{pstd}Scalars{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(N)}}number of observations in the common sample{p_end}
{p2col:{cmd:e(N_g)}}number of panels in the estimation sample{p_end}
{p2col:{cmd:e(Ti_min)}}minimum number of usable dates per panel{p_end}
{p2col:{cmd:e(Ti_med)}}median number of usable dates per panel{p_end}
{p2col:{cmd:e(Ti_max)}}maximum number of usable dates per panel{p_end}
{p2col:{cmd:e(singletons)}}panels with one usable observation{p_end}
{p2col:{cmd:e(segments)}}number of runs of consecutive usable dates{p_end}
{p2col:{cmd:e(lags)}}number of lags{p_end}
{p2col:{cmd:e(n_interact)}}number of interaction variables{p_end}
{p2col:{cmd:e(fe)}}1 for panel fixed effects, 0 for pooled OLS{p_end}
{p2col:{cmd:e(zcontrol)}}1 if {cmd:zcontrol} was specified, 0 otherwise{p_end}
{p2col:{cmd:e(hominterc)}}number of initial equations without the {cmd:zcontrol} terms{p_end}
{p2col:{cmd:e(omitted_controls)}}total additive terms absorbed across equations{p_end}
{p2col:{cmd:e(has_irf)}}1 if conditional IRFs were computed, 0 otherwise{p_end}
{p2colreset}{...}

{pstd}Macros{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(cmd)}}{cmd:ipvar}{p_end}
{p2col:{cmd:e(cmdline)}}command as entered{p_end}
{p2col:{cmd:e(ipvar_version)}}version of {cmd:ipvar}{p_end}
{p2col:{cmd:e(depvars)}}dependent variables in recursive order{p_end}
{p2col:{cmd:e(interact)}}variables in {cmd:interact()}, in order{p_end}
{p2col:{cmd:e(exog)}}variables in {cmd:exog()}, in order{p_end}
{p2col:{cmd:e(panelvar)}}panel identifier{p_end}
{p2col:{cmd:e(timevar)}}time variable{p_end}
{p2col:{cmd:e(vce)}}{cmd:ols}{p_end}
{p2col:{cmd:e(vcetype)}}{cmd:Conventional OLS}{p_end}
{p2col:{cmd:e(properties)}}{cmd:b V}{p_end}
{p2col:{cmd:e(ip19_token)}}internal identifier for the fitted model{p_end}
{p2colreset}{...}

{pstd}Matrices{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(b)}}estimated coefficients, with equation and term names{p_end}
{p2col:{cmd:e(V)}}block-diagonal conventional OLS covariance matrix{p_end}
{p2col:{cmd:e(B_struct)}}structural coefficients, with terms in rows and equations in columns, including zeros for excluded terms{p_end}
{p2col:{cmd:e(Sigma)}}diagonal matrix of structural innovation variances{p_end}
{p2col:{cmd:e(df_eq)}}residual degrees of freedom by equation{p_end}
{p2col:{cmd:e(restrictions)}}matrix of slope restrictions, zero by default{p_end}
{p2colreset}{...}

{pstd}Functions{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(sample)}}marks observations in the estimation sample{p_end}
{p2colreset}{...}

{marker irf_results}{...}
{pstd}{bf:Additional results after impulse() and response()}{p_end}

{pstd}Scalars{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(irf_horizon)}}last horizon{p_end}
{p2col:{cmd:e(irf_plotfrom)}}first horizon displayed in the graph{p_end}
{p2col:{cmd:e(irf_shocksize)}}signed shock size{p_end}
{p2col:{cmd:e(irf_stdshock)}}1 for a shock in innovation standard deviations{p_end}
{p2col:{cmd:e(irf_cumulative)}}1 for cumulative responses{p_end}
{p2col:{cmd:e(irf_rho_low)}}spectral radius in the first scenario{p_end}
{p2col:{cmd:e(irf_rho_high)}}spectral radius in the second scenario{p_end}
{p2col:{cmd:e(irf_level)}}confidence level for the IRFs{p_end}
{p2col:{cmd:e(irf_reps)}}number of requested attempts{p_end}
{p2col:{cmd:e(irf_valid)}}number of valid paired replications{p_end}
{p2col:{cmd:e(irf_excluded)}}requested attempts minus valid replications{p_end}
{p2col:{cmd:e(irf_failed)}}failed attempts, including studentization failures{p_end}
{p2col:{cmd:e(irf_student_failed)}}number of studentization failures{p_end}
{p2col:{cmd:e(irf_unstable)}}attempts found unstable in either scenario{p_end}
{p2col:{cmd:e(irf_stableonly)}}1 if unstable draws were excluded by request{p_end}
{p2col:{cmd:e(irf_seed)}}specified seed or -1 if the stream continued{p_end}
{p2col:{cmd:e(irf_blocklength)}}block length in calendar periods or 0{p_end}
{p2col:{cmd:e(irf_refit_mismatch)}}1 if the bootstrap and original estimators differ{p_end}
{p2colreset}{...}

{pstd}Macros{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(irf_impulse)}}variable receiving the shock{p_end}
{p2col:{cmd:e(irf_response)}}response variable{p_end}
{p2col:{cmd:e(irf_condition)}}selected interaction variable or {cmd:explicit scenarios}{p_end}
{p2col:{cmd:e(irf_scenario_source)}}{cmd:percentiles}, {cmd:at}, or {cmd:scenarios}{p_end}
{p2col:{cmd:e(irf_bootstrap)}}bootstrap method{p_end}
{p2col:{cmd:e(irf_refit)}}bootstrap estimator, {cmd:fe} or {cmd:pooled}{p_end}
{p2col:{cmd:e(irf_biascorrect)}}bias correction, {cmd:none} or {cmd:spj}{p_end}
{p2col:{cmd:e(irf_citype)}}confidence interval rule{p_end}
{p2col:{cmd:e(irf_center)}}point estimate used in the table and graph{p_end}
{p2col:{cmd:e(irf_student_vce)}}covariance estimator for {cmd:studentized} only{p_end}
{p2colreset}{...}

{pstd}Matrices{p_end}
{p2colset 9 33 35 2}{...}
{p2col:{cmd:e(irf_scenarios)}}two rows of values, with columns in {cmd:interact()} order{p_end}
{p2col:{cmd:e(B_irf)}}coefficients used for IRFs, corrected if requested{p_end}
{p2col:{cmd:e(irf_table)}}horizons, reported responses, and confidence limits{p_end}
{p2col:{cmd:e(irf_original)}}original-sample responses, corrected if requested{p_end}
{p2col:{cmd:e(irf_uncorrected)}}responses based on the uncorrected OLS estimates{p_end}
{p2col:{cmd:e(irf_bootstrap_mean)}}means of the valid responses, missing with {cmd:reps(0)}{p_end}
{p2col:{cmd:e(irf_se)}}original delta-method standard errors, missing unless {cmd:citype(studentized)} is used{p_end}
{p2colreset}{...}

{pstd}
{cmd:e(irf_original)}, {cmd:e(irf_uncorrected)}, {cmd:e(irf_bootstrap_mean)},
and {cmd:e(irf_se)} have one row per horizon and three columns in the
order {cmd:low}, {cmd:high}, and {cmd:difference}.{p_end}

{marker author}{...}
{title:Author}

{pstd}
The Stata code for {cmd:ipvar} was developed by {bf:Yannick Lucotte},
Full Professor of Economics at the University of Orléans.{p_end}

{p2colset 5 24 26 2}{...}
{p2col:University email}{browse "mailto:yannick.lucotte@univ-orleans.fr":yannick.lucotte@univ-orleans.fr}{p_end}
{p2col:Alternative email}{browse "mailto:ylucotte@gmail.com":ylucotte@gmail.com}{p_end}
{p2colreset}{...}

{pstd}
Lucotte and his coauthors have used the interacted panel VAR (IPVAR)
framework to study monetary policy transmission, credit procyclicality,
inflation dynamics, and macroprudential policy.  These {help ipvar##applications:empirical applications}
appeared in the {it:International Journal of Finance & Economics} (IJFE),
the {it:Journal of Banking & Finance} (JBF), {it:Finance Research Letters},
and {it:Comparative Economic Studies}.{p_end}

{marker refs}{...}
{title:References}

{marker methodology}{...}
{pstd}{bf:Methodological references}{p_end}

{marker dhaene2015}{...}
{phang}
Dhaene, G., and K. Jochmans.  2015.  Split-panel Jackknife Estimation of Fixed-effect Models.
{it:The Review of Economic Studies} 82(3), 991–1030.
{browse "https://doi.org/10.1093/restud/rdv007":10.1093/restud/rdv007}.{p_end}

{marker shao2010}{...}
{phang}
Shao, X.  2010.  The Dependent Wild Bootstrap.
{it:Journal of the American Statistical Association} 105(489), 218–235.
{browse "https://doi.org/10.1198/jasa.2009.tm08744":10.1198/jasa.2009.tm08744}.{p_end}

{marker towbin2013}{...}
{phang}
Towbin, P., and S. Weber.  2013.  Limits of floating exchange rates: The role of foreign currency debt and import structure.
{it:Journal of Development Economics} 101, 179–194.
{browse "https://doi.org/10.1016/j.jdeveco.2012.10.007":10.1016/j.jdeveco.2012.10.007}.{p_end}

{marker applications}{...}
{pstd}{bf:Selected empirical applications of the IPVAR model}{p_end}

{phang}
Cuestas, J. C., Y. Lucotte, and N. Reigl.  2022.  The evolution and heterogeneity of credit procyclicality in Central and Eastern Europe.
{it:International Journal of Finance & Economics} 27(1), 911–942.
{browse "https://doi.org/10.1002/ijfe.2183":10.1002/ijfe.2183}.{p_end}

{phang}
Leroy, A., and Y. Lucotte.  2016.  Structural and Cyclical Determinants of Bank Interest-Rate Pass-Through in the Eurozone.
{it:Comparative Economic Studies} 58(2), 196–225.
{browse "https://doi.org/10.1057/ces.2016.6":10.1057/ces.2016.6}.{p_end}

{phang}
Leroy, A., and Y. Lucotte.  2019.  Competition and credit procyclicality in European banking.
{it:Journal of Banking & Finance} 99, 237–251.
{browse "https://doi.org/10.1016/j.jbankfin.2018.12.004":10.1016/j.jbankfin.2018.12.004}.{p_end}

{phang}
Lucotte, Y., and F. Pradines-Jobet.  2023.  The inflation loop is not a myth.
{it:Finance Research Letters} 55, 103970.
{browse "https://doi.org/10.1016/j.frl.2023.103970":10.1016/j.frl.2023.103970}.{p_end}

{phang}
Lucotte, Y., and F. Pradines-Jobet.  2026.  The Art of Conducting Macropru.
{it:International Journal of Finance & Economics} 31(3), 3981–4001.
{browse "https://doi.org/10.1002/ijfe.70130":10.1002/ijfe.70130}.{p_end}

{marker alsosee}{...}
{title:Also see}

{psee}
{helpb xtset}, {helpb xtvar}, {helpb var}, {helpb irf create},
{helpb tsvarlist}, {helpb ereturn}{p_end}
