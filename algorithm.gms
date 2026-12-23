*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - algorithm.gms
* Solution algorithm: generate, solve and converge the model
*-------------------------------------------------------------------------------

*-------------------------------------------------------------------------------
* Initialization [sets, parameters and default values]
*-------------------------------------------------------------------------------

$batinclude 'algo/solve' init

$batinclude 'algo/conv' init

$batinclude 'report' init

*-------------------------------------------------------------------------------
* Generation of the model's equations
*-------------------------------------------------------------------------------

$batinclude 'algo/model' %coalitions%

$batinclude 'algo/forsameclt' %coalitions%

*-------------------------------------------------------------------------------
* Main loop
*-------------------------------------------------------------------------------

stop_run = 0;
count_run = 1;
loop(to_run(run)$(stop_run eq 0),

$batinclude 'report' txtrun

$batinclude 'modules' before_nashloop

*-------------------------------------------------------------------------------
* Nash loop
*-------------------------------------------------------------------------------

stop_nash = 0;
loop(siter$((stop_nash eq 0) or (ord(siter) le %min_iter%)),

$batinclude 'modules' before_solve

$if set dynamic_calibration $batinclude 'modules' dynamic_calibration

$batinclude 'modules' before_solve_extcall

$batinclude 'algo/conv' before_solve
    
$batinclude 'algo/solve' %coalitions%

$include 'algo/compute_marginal'

$batinclude 'algo/conv' internal_markets

$batinclude 'algo/conv' check_convergence

$batinclude 'algo/conv' external_markets

$batinclude 'algo/conv' update_price

$batinclude 'modules' after_solve

$batinclude 'report' txtnash

$batinclude 'report' gdxtemp

* Abort if the same coalitions stay infeasible
$batinclude 'algo/conv' check_stuck

* Stop if all converged
if( (sum(ierr, 1$(allerr(run,siter,ierr) le errtol(ierr))) eq (card(ierr))) and all_%converged_if_all%(run,siter) and (ord(siter) ge %min_iter%),
  stop_nash = 1;
);

* End of nash loop
);

loop(siter$(ord(siter) eq card(siter)),
$batinclude 'modules' before_solve
$if set dynamic_calibration $batinclude 'modules' dynamic_calibration
$batinclude 'modules' after_solve
);

loop(siter$((stop_nash eq 0) and (ord(siter) eq card(siter))),
$batinclude 'report' txtmaxiter
);

if(stop_nash eq 1,
$batinclude 'report' txtconverged
);

$batinclude 'modules' after_nashloop

$batinclude 'report' gdxrun

* End of run loop
count_run = count_run + 1;
);
