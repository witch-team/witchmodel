*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_bunkers.gms
* Generic bunker module
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

* Bunker and Air CO2 Emissions
set e / 
co2_bunk
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
co2.co2_bunk
/;

set jbunk(jfed)  / /;

set fuel_bunk(fuel,jbunk) 'map fuel and bunker sector' /  /;

*------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin %datapath%data_validation
parameter wemi_valid_bunk(*,t);
$loaddc wemi_valid_bunk=wemi_valid_ceds
parameter bunk_fuel_valid(*,*,t);
$loaddc bunk_fuel_valid=bunk_fuel_valid_weo
$gdxin

csi('rhc',jbunk,t,n) = 0;
csi('advbiofuel',jbunk,t,n) = 0; # csi not necessary for biomass
csi('trbiofuel',jbunk,t,n) = 0;  # csi not necessary for biomass
csi('oil',jbunk,t,n) = 0;        # not in the national energy balance

*------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable BUNK_FUEL(jbunk,fuel,t,n) 'Energy sources consumed by international bunkers [TWh]';
loadvarbnd(BUNK_FUEL,'(jbunk,fuel,t,n)',0,0,+inf);

positive variable BUNK_FUEL_H2(jbunk,t,n) 'Hydrogen usage by international bunkers [TWh]';
loadvarbnd(BUNK_FUEL_H2,'(jbunk,t,n)',0,0,inf);
 
*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqbunk_cost_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Add bunker fuel cost
eqbunk_cost_%clt%(t,n,jbunk)$(mapn_th('%clt%'))..
  COST_EN(jbunk,t,n) =e= sum(fuel$(fuel_bunk(fuel,jbunk)), 
                            MCOST_FUEL(fuel,t,n) * BUNK_FUEL(jbunk,fuel,t,n));

*------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(BUNK_FUEL,'(jbunk,fuel,t,n)')
tfixvar(BUNK_FUEL_H2,'(jbunk,t,n)')
*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

BUNK_FUEL
BUNK_FUEL_H2

jbunk
fuel_bunk

$endif
