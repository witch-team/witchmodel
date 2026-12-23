*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/core_algorithm.gms
* Algorithm
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Required conf variables
$if not set baseline $abort 'ERROR: baseline is not defined'
$if not set policy   $abort 'ERROR: policy is not defined'
$if not set startgdx $abort 'ERROR: startgdx is not defined'

* Convergence algorithm
$setglobal algo 'admm' # ADMM algorithm
*$setglobal algo 'taton' # Tatonnement algorithm

* Stopping convergence criteria if all coalitions are {optimal|feasible}
$setglobal converged_if_all optimal

* Toggle GDX generation at each Nash iteration [for debugging purpose]
*$setglobal outgdx_iter

* Default maximum number of nash-loop iterations
$setglobal max_iter 50

* Minimum number of nash-loop iterations
$setglobal min_iter 3
* Abort after this number of iterations with same infeasible coalitions
$setglobal max_infes_repeat 3
* Seconds to wait between solution checks in the nash
$setglobal sleep_factor 0.1
* Max seconds to wait for solutions in the nash loop
$setglobal max_soltime 1e7
* Max solver iterations
$setglobal max_soliter 1e8
* # equations to include in the equation listing 
$setglobal limrow 0 
* # columns to include in the column listing 
$setglobal limcol 0 

* Solve statement parameters
$setglobal pb_type nlp
$setglobal pb_obj UTILITY
$if %algo%=='admm' $setglobal pb_obj OBJADMM

* ADMM algorithm parameters
* Initial value for rho in the oil market
$setglobal admm_rho_oil 3e-9
* Initial value for rho in the carbon markets
$setglobal admm_rho_nip 2e0

* Convergence tolerance for the primary energy supply
$setglobal errtol_pes 0.1
*$if %baseline%=='ssp5' $setglobal errtol_pes 0.5

* Convergence tolerance for the investments
$setglobal errtol_inv 0.5
*$if %baseline%=='ssp5' $setglobal errtol_inv 3.0

* Convergence tolerance for the oil market
$setglobal errtol_oil 0.005
$if %baseline%=='ssp1' $setglobal errtol_oil 0.01
$if %baseline%=='ssp3' $setglobal errtol_oil 0.01
*$if %baseline%=='ssp3' $setglobal errtol_oil 0.05
*$if %baseline%=='ssp5' $if set calibration $setglobal errtol_oil 0.08

* Nosolve = one Nash-loop iteration, zero solver iterations, zero reruns, in-memory
$ifthen.ns set nosolve
$setglobal max_iter 1
$setglobal max_soliter 0
$setglobal rerun 0
$setglobal solvergrid memory
$endif.ns

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set ierr 'Entries used for checking convergence' / 
inv
pes
oil
/;

set siter 'Iteration index' / i1*i%max_iter% /;
alias(siter, ssiter, sssiter, siterm1);

set pre_siter(siterm1, siter) 'Precedence set, siterm1 is the predecessor of siter';
pre_siter(siterm1,siter)$(ord(siter) = ord(siterm1) + 1) = yes; 

scalar timer      'Timer used to keep track of elapsed solve time';
scalar stop_run   'Flag to signal final convergence or error in the run loop';
scalar stop_nash  'Flag to signal final convergence or error in the Nash loop';
scalar count_run  'Counter for runs';

set conf 'model configuration'/
'modelversion'.'%modelversion%'
'baseline'.'%baseline%'
'policy'.'%policy%'
'datapath'.'%datapath%'
'regions'.'%n%'
'n'.'%n%'
'startgdx'.'%startgdx%'
'baugdx'.'%baugdx%'
'tfpgdx'.'%tfpgdx%'
'calibgdx'.'%calibgdx%'
'nameout'.'%nameout%'
'outgdx'.'%outgdx%'
'gamsversion'.'%system.GamsVersion%'
'gamsrelease'.'%system.GamsRelease%'
'HostPlatform'.'%system.HostPlatform%'
'UserName'.'%system.UserName%'
'ComputerName'.'%system.ComputerName%'
'JobTime'.'%system.Time%'
'JobDate'.'%system.Date%'
'JobDate1'.'%system.Date1%'
$if set startboost 'startboost'.'enabled'
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Convergence tolerance
parameter errtol(ierr) 'Error tolerances for convergence';
errtol('oil')   = %errtol_oil%;
errtol('inv')   = %errtol_inv%;
errtol('pes')   = %errtol_pes%;

* ADMM parameters in the objective function
parameter 
    rho_admm(*,t) 'ADMM penalty coefficient'
    u_admm(*,t) 'ADMM dual variable scaled'
    x_admm(*,t,n) 'Regional trade imbalance'
    xbar_admm(*,t) 'Agregated global trade imbalance'
;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

rho_admm('oil',t) = %admm_rho_oil%;
rho_admm(c_mkt,t) = %admm_rho_nip%;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

$if %algo%=='admm' variable OBJADMM 'Objective function with ADMM';

*-------------------------------------------------------------------------------
$elseif %phase%=='policy'

* Load completely the starting point from GDX file if startboost flag is set
$if set startboost $setglobal startboostgdx '%startgdx%';

* Load previous solution if available
$ifthen.b not set vanilla  
$ifthen.c exist '%resdir%%outgdx%.gdx'
$setglobal startboost
$setglobal startboostgdx '%resdir%%outgdx%.gdx';
$endif.c
$endif.b

$if set startboostgdx execute_loadpoint '%startboostgdx%';

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

$if %algo%=='admm' eqobj_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

$ifthen.admm %algo%=='admm'
* Add ADMM penalty terms to the objective function for oil trade and emissions trading
* This implements the ADMM exchange optimization algorithm from Boyd et al. (2011)
* Reference: "Distributed Optimization and Statistical Learning via ADMM"
* http://stanford.edu/~boyd/papers/pdf/admm_distr_stats.pdf (Section 7.1)
eqobj_%clt%..
    OBJADMM =e= UTILITY 
        # Oil market penalty term ADMM
        - sum(t, rho_admm('oil',t) / (2 * card(nn)) *
            sum(n$(mapn('%clt%') and trading_t('oil',t,n)),
                power(
                    # Regional oil trade balance (x_i)
                    (Q_FUEL('oil',t,n) + sum(jbunk,BUNK_FUEL(jbunk,'oil',t,n)) - Q_OUT('oil',t,n))
                    - x_admm('oil',t,n)      # Previous regional balance (x_i^k)
                    + xbar_admm('oil',t)     # Global aggregated balance (xbar^k) 
                ,2)
            ))
        # Oil proximal regularization term
        - sum(t, rho_admm('oil',t) * proximal_weight('oil',t)* (card(nn) - 1) / (2 * card(nn)) *
            sum(n$(mapn('%clt%') and trading_t('oil',t,n)),
                power(
                    # Regional oil trade balance (x_i)
                    (Q_FUEL('oil',t,n) + sum(jbunk,BUNK_FUEL(jbunk,'oil',t,n)) - Q_OUT('oil',t,n))
                    - x_admm('oil',t,n)      # Previous regional balance (x_i^k)
                ,2)
            ))
        # Emissions trading penalty term  
        - sum((c_mkt,t), rho_admm(c_mkt,t) / 2 *
            sum(n$(mapn('%clt%') and trading_t(c_mkt,t,n)),
                power(
                    Q_EMI(c_mkt,t,n)         # Regional emissions (x_i)
                    - x_admm(c_mkt,t,n)      # Previous regional emissions (x_i^k)
                    + xbar_admm(c_mkt,t)     # Global aggregated emissions (xbar^k)
                    + u_admm(c_mkt,t)        # Scaled dual variable (u_i^k)
                ,2)
            ))
    ;
$endif.admm

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
ierr
siter
conf

* Parameters
errtol
stop_nash
stop_run

$endif
