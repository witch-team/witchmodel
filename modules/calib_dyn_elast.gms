*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_dyn_elast.gms
* Elasticities Dynamic calibration
* - Implement time-varying elasticities
*
* Options:
* - Time-varying Elasticity of Substitution (default) or Constant ($setglobal ces_fixed)
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Time-varying Elasticity of Substitution
* By default (SSP2, elffren elasticity is increasing from 5 to 10 by 2100)
$setglobal ela_endvalue_elffren 10
$setglobal ela_endvalue_elff 2
$setglobal ela_endvalue_el2 2
$setglobal ela_endvalue_elintren 2
$setglobal ela_startyear 2005
$setglobal ela_endyear 2100
$setglobal ela_startvalue_en 2/3
$setglobal ela_endvalue_en 2/3
$setglobal ela_startyear_en 2005
$setglobal ela_endyear_en 2100
$ifthen.l %baseline% == 'ssp1'
$setglobal ela_endvalue_elffren 50
$elseif.l %baseline% == 'ssp2'
$setglobal ela_endvalue_elffren 10
$elseif.l %baseline% == 'ssp3'
$setglobal ela_endvalue_elffren 7
$elseif.l %baseline% == 'ssp4'
$setglobal ela_endvalue_elffren 50
$elseif.l %baseline% == 'ssp5'
$setglobal ela_endvalue_elffren 7
$endif.l
$if set ces_fixed $setglobal ela_endvalue_elffren 5
*-------------------------------------------------------------------------------

$elseif %phase%=='compute_data'

* Implementation of time-varying CES elasticities linearly
* Elasticities (rho): elffren: 5 (0.8), elff: 2 (0.5), el2: 2 (0.5) (nuclear with rest), elintren: 2 (0.5), en: 2/3 (-0.5)
* rho = (ela - 1) / ela = 1 - 1 / ela 
* ela = 1 / (1 - rho)

* Initialisation
rho('en',t) = 1 - 1 / (%ela_startvalue_en%);

* Linear change in elasticity from %ela_startyear% to %ela_endyear%
rho('elffren',t) =  1 - 1 / ( (1 / (1 - rho('elffren','1')) ) * ((%ela_endyear% - year(t))/(%ela_endyear%-%ela_startyear%)) + %ela_endvalue_elffren% * ((year(t)-%ela_startyear%)/(%ela_endyear%-%ela_startyear%)) );
rho('elff',t) =  1 - 1 / ( (1 / (1 - rho('elff','1')) ) * ((%ela_endyear% - year(t))/(%ela_endyear%-%ela_startyear%)) + %ela_endvalue_elff% * ((year(t)-%ela_startyear%)/(%ela_endyear%-%ela_startyear%)) );
rho('el2',t) =  1 - 1 / ( (1 / (1 - rho('el2','1')) ) * ((%ela_endyear% - year(t))/(%ela_endyear%-%ela_startyear%)) + %ela_endvalue_el2% * ((year(t)-%ela_startyear%)/(%ela_endyear%-%ela_startyear%)) );
rho('elintren',t) =  1 - 1 / ( (1 / (1 - rho('elintren','1')) ) * ((%ela_endyear% - year(t))/(%ela_endyear%-%ela_startyear%)) + %ela_endvalue_elintren% * ((year(t)-%ela_startyear%)/(%ela_endyear%-%ela_startyear%)) );
rho('en',t)$(year(t) gt %ela_startyear_en%) =  1 - 1 / ( %ela_startvalue_en% * ((%ela_endyear_en% - year(t)) / (%ela_endyear_en%-%ela_startyear_en%)) + 
                                                         %ela_endvalue_en% * ((year(t) - %ela_startyear_en%) / (%ela_endyear_en%-%ela_startyear_en%)) );
* After %ela_endyear%, elasticities remain constant
rho('elffren',t)$(year(t) gt %ela_endyear%) = valuein(%ela_endyear%, rho('elffren',tt));
rho('elff',t)$(year(t) gt %ela_endyear%) = valuein(%ela_endyear%, rho('elff',tt));
rho('el2',t)$(year(t) gt %ela_endyear%) = valuein(%ela_endyear%, rho('el2',tt)); 
rho('elintren',t)$(year(t) gt %ela_endyear%) = valuein(%ela_endyear%, rho('elintren',tt)); 
rho('en',t)$(year(t) gt %ela_endyear_en%) = valuein(%ela_endyear_en%, rho('en',tt)); 

$endif

