*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_bunkers_aviation.gms
* Aviation module
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

* Bunker and Air CO2 Emissions
set e / 
co2_bunk_air
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
co2_bunk.co2_bunk_air
/;

set e_tax(e) 'Taxed emissions' /
co2_bunk_air
/;

set sys 'emission adjustement inventory' /
co2_bunk_air
/;

set j            / bunk_air /;
set jreal(j)     / bunk_air /;
set jfed(jreal)  / bunk_air /;
set jbunk(jfed)  / bunk_air /;
set jpenalty(j)  / bunk_air /;


set fuel_bunk(fuel,jbunk) 'map fuel and bunker sector' / 
advbiofuel.bunk_air
oil.bunk_air
trbiofuel.bunk_air
rhc.bunk_air
/;

set ccy /
avi_h2
/;

*------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter avi_ela(*,t) 'Elasticities on RPKPC';
scalar avi_lr 'Aviation fuel efficiency improvement rate' /-0.02/ ;
scalar h2_extra_avicost 'Additional cost of hydrogen to be used in aviation multiplier' / 3e-4 / ;
parameter trade_ela(*) 'Trade formula elasiticities and coefficients';
parameter rpk_coeff(t) 'Coefficient for converting RPK [Revenue Person Kilometers] to aviation fuel demand in [TWh]';
parameter rpk_coeff0(t) 'Initial Coefficient for converting RPK [Revenue Person Kilometers] to aviation fuel demand in [TWh]';
parameter bunk_air_fuel_historical(t); #IATA data
bunk_air_fuel_historical(t)$(year(t) eq 2005) = 2250;
bunk_air_fuel_historical(t)$(year(t) eq 2010) = 2750;
bunk_air_fuel_historical(t)$(year(t) eq 2015) = 3194;
bunk_air_fuel_historical(t)$(year(t) eq 2020) = 2080;

$gdxin %datapath%data_mod_bunkers
parameter rpkc0(n) 'Revenue Person Kilometers Per Capita in 2020 [Unit?]';
$loaddc rpkc0
$gdxin

*------------------------------------------------------------------------
$elseif %phase%=='compute_data'

*Source: https://www.iata.org/en/iata-repository/publications/economic-reports/estimating-air-travel-demand-elasticities---by-intervistas/
avi_ela('oil',t) = -0.01 * tperiod(t) - 0.05724 ;
avi_ela('gdp',t) = 2.61 * tperiod(t)**(-0.25);

*------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable RPKPC(t,n) 'Revenue Person Kilometers Per Capita [Unit?]';
loadvarbnd(RPKPC,'(t,n)',1e-5,0,+inf);
RPKPC.fx(t,n)$(year(t) le 2020) = rpkc0(n);
RPKPC.scale(t,n) = 1e3;

* Coefficient to relate rpk with fuel usage, and efficiency improvement overtime
rpk_coeff0(t) = bunk_air_fuel_historical(t) / sum(n, RPKPC.l(t,n)*l(t,n))*1000;
rpk_coeff(t)$(year(t) le 2020) = rpk_coeff0(t);
rpk_coeff(t)$(year(t) gt 2020) = valuein(2020, rpk_coeff0(tt)) * (tperiod(t) + 1)**avi_lr ;
 
BUNK_FUEL.fx('bunk_air','oil',t,n)$(year(t) le 2020) = rpk_coeff(t) * RPKPC.l(t,n) * l(t,n) * 1e-3 ;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqbunk_air_%clt%
eqq_cost_avih2_%clt%
eq_qemi_bunk_air_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Aviation supply & demand balance - equates total fuel use (conventional + hydrogen) with demand based on RPK
eqbunk_air_%clt%(t,n)$(mapn_th('%clt%') and (year(t) gt 2020))..
    sum(fuel$fuel_bunk(fuel,'bunk_air'), BUNK_FUEL('bunk_air',fuel,t,n)) + 
    BUNK_FUEL_H2('bunk_air',t,n) =e= rpk_coeff(t) * RPKPC.l(t,n) * l(t,n) * 1e-3;

* Additional infrastructure and operational costs for hydrogen use in aviation 
eqq_cost_avih2_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_Y('avi_h2',t,n) =e= BUNK_FUEL_H2('bunk_air',t,n) * h2_extra_avicost;

* International aviation CO2 emissions by region - only from conventional fuels
eq_qemi_bunk_air_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_bunk_air',t,n)$(not tfix(t)) =e= 
    sum(fuel$fuel_bunk(fuel,'bunk_air'), 
        emi_st(fuel) * emi_sys('co2_bunk_air',t,n) * BUNK_FUEL('bunk_air',fuel,t,n));

*------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* RPKPC calculation based on its elasticities on fuel price & GDP
RPKPC.l(t,n)$(not tfix(t) and year(t) le 2020) = rpkc0(n);
RPKPC.l(t,n)$(not tfix(t) and year(t) gt 2020) = rpkc0(n) *
                    exp(avi_ela('gdp',t) * log(Q.l('y',t,n) / valuein(2020,Q.l('y',tt,n))) +
                        avi_ela('oil',t) * log((MCOST_FUEL.l('oil',t,n) +
                                              carbonprice(t,n) * emi_st('oil')) /
                                              valuein(2020,MCOST_FUEL.l('oil',tt,n)) +
                                              valuein(2020,carbonprice(tt,n)) * emi_st('oil')));

* Allowing hydrogen in aviation only after year 2040
BUNK_FUEL_H2.fx('bunk_air',t,n)$(year(t) < 2040) = BUNK_FUEL_H2.lo('bunk_air',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='dynamic_calibration'

* Calibration to CEDS emissions (fixed until 2020)
emi_sys('co2_bunk_air',t,n)$(year(t) le 2020) = wemi_valid_bunk('co2_bunk_air',t) / 
      sum((fuel,nn)$fuel_bunk(fuel,'bunk_air'), emi_st(fuel) * BUNK_FUEL.l('bunk_air',fuel,t,nn)); 
emi_sys('co2_bunk_air',t,n)$(year(t) gt 2020) = valuein(2020, emi_sys('co2_bunk_air',tt,n));

*------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(RPKPC,'(t,n)')

*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

RPKPC

avi_ela
rpk_coeff
rpk_coeff0
trade_ela

$endif
