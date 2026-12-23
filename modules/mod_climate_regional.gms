*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_climate_regional.gms
* Regional Climate Module
*
* This module implements country-level temperature changes based on global mean
* temperature (GMT). It uses coefficients derived from CMIP5 climate models to
* translate GMT into regional temperature changes.
*
* The module allows for heterogeneous climate impacts across regions, as warming
* patterns vary geographically. For example, high latitude regions typically
* experience more warming than the global average.
*-------------------------------------------------------------------------------

$ifthen %phase%=='include_data'

$gdxin '%datapath%data_mod_climate_regional'

parameter climate_region_coef(*,n)  'Estimated coefficients to link GMT and regional-level mean temperatures';
$loaddc climate_region_coef

$gdxin

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable TEMP_REGION(t,n) 'Near surface average Temperature [C]';
loadvarbnd(TEMP_REGION,'(t,n)',climate_region_coef('base_temp',n),-inf, +inf);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

$ifthen.x set solve_climate
eq_temp_region_%clt%
$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

$ifthen.x set solve_climate

* Converts global mean temperature to regional temperature
eq_temp_region_%clt%(t, n)$mapn_th('%clt%')..
    TEMP_REGION(t,n) =e= climate_region_coef('alpha_temp',n) 
                         + climate_region_coef('beta_temp',n) * TEMP('atm',t,n);

$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(TEMP_REGION,'(t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='after_solve'

$ifthen.x not set solve_climate

TEMP_REGION.l(t,n) = climate_region_coef('alpha_temp',n) 
                     + climate_region_coef('beta_temp',n) * TEMP.l('atm',t,n);

$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

TEMP_REGION
climate_region_coef

$endif
