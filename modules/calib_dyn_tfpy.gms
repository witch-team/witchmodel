*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_dyn_tfpy.gms
* TFP dynamic calibration on capital-labor
* - Set population to the GDP/population data used
* - Disable with --calibrate_tfpy=no
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* By default, GDP/population/EI data comes from baseline scenario
$if not set tfpscen $setglobal tfpscen '%baseline%'

* Minimum TFP value
$setglobal tfpy_min 0.05

* By default, creates and overwrites start and data_tfp files
$setglobal tfpoutgdx '%datapath%data_tfp_%tfpscen%.gdx'

* Iteration from which starting to calibrate
$setglobal start_calib_iter 4
$setglobal min_iter 4

$setglobal calibrate_tfpy yes

* Error tolerances for convergence (in % of GDP/TPES averaged over time and regions)
$setglobal errtol_tfpy 0.1

$setglobal nodectfpy 2125

* Specific option for SSP5
$ifthen.ssp5 %tfpscen%=="ssp5"
$setglobal errtol_tfpy 0.2
$setglobal fix_tfpn_end 2125
$endif.ssp5

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

$if %calibrate_tfpy%=='yes' set ierr / tfpy /;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$ifthen.c %calibrate_tfpy%=='yes'
errtol('tfpy')=%errtol_tfpy%;
$endif.c

parameters 
tfpy_iter(siter,t,n) 'TFP Y per iteration'
delta_tfpy(t,n)      'Change in tfpy'
;

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

if((stop_nash ne 1),

* TFPY Calibration

$ifthen.c %calibrate_tfpy%=='yes'

delta_tfpy(t,n) = ykali(t,n) / Q.l('y',t,n) - 1;

tfpy(t,n)$(ord(siter) eq 1 and tcalib(t)) = 1;

tfpy(t,n)$(ord(siter) gt 1 and tcalib(t)) = (((((Q.l('y',t,n) + 
                      sum(fuel, COST_FUEL.l(fuel,t,n))) / q0('y',t,n))**rho('y',t) -
    alpha('fen',t,n)*(Q.l('fen',t,n)/q0('fen',t,n))**rho('y',t))/alpha('kl',t,n))**(1/rho('y',t)) ) /
    (Q.l('kl',t,n)/q0('kl',t,n));

tfpy(t,n)$(ord(siter) ge %start_calib_iter% and tproj(t)) = tfpy(t,n) * (1 + delta_tfpy(t,n));

$if %calibrate_tfpn%=='no' tfpy(t,n)$tfix(t) = tfpy_ssp2(t,n);

* If over i10, take moving average
tfpy_iter(siter,t,n) = tfpy(t,n);

tfpy(tlast,n) = sum(pre(t, tlast), tfpy(t,n));
tfpy(t,n) = max(tfpy(t,n), %tfpy_min%);

* Convergence error
allerr(run,siter,'tfpy')= 100 * sum((t,n)$(not tfix(t) and tproj(t) and year(t) le 2100),
                                    abs((Q.l('y',t,n) - ykali(t,n))) / ykali(t,n)) / 
                                sum((t,n)$(not tfix(t) and tproj(t) and year(t) le 2100), 1);

tfpy_iter(siter,t,n) = tfpy(t,n);

$endif.c

);

*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'

tfpy
ykali

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Parameters
delta_tfpy
tfpy_iter

$endif

