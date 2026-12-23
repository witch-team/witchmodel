*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_trbiofuel.gms
* Traditional biofuels Module
* - Require the precedence of mod_landuse
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set fuel / trbiofuel 'Traditional biofuel' /;
set s(fuel) / trbiofuel /;
set fuel_own_qfuel(fuel) / trbiofuel /;

set j 'Energy Technology Sectors' /neltrbiofuel/;

set jreal(j) 'Actual Energy Technology Sectors' /neltrbiofuel/;
set jnel(jreal) 'Non-electrical Actual Energy Technology Sectors' /neltrbiofuel/;
set jfed(jreal) 'Actual Energy Technology Sectors fed by PES' /neltrbiofuel/;
set jnel_ren(jreal) 'Renewable power generation technologies' /neltrbiofuel/;

set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
    nelbio.neltrbiofuel
/;

set ccy /
trbio_sub
/;

*------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_trbiofuel'
parameter trbiofuel_max(n) 'Max traditionnal Biofuel production';
$loaddc trbiofuel_max
$gdxin
trbiofuel_max(n) = max(trbiofuel_max(n), 
                       valuein(2020, q_fuel_valid_weo('trbiofuel',tt,n)) * 2.5);

parameter mcost_trbiofuel0 'Initial cost of trbiofuel conversion';
*https://papers.ssrn.com/sol3/papers.cfm?abstract_id=1622922. 1.4$/gallon
mcost_trbiofuel0 = 6.76e-5;

parameter trbiofuel_costred(t) 'Cost reduction coefficient of traditional biofuel conversion from biomass';
*https://www.sciencedirect.com/science/article/abs/pii/S0301421508003996
trbiofuel_costred(t) = max((1 - (0.008 * (year(t) - 2000) / 5)), 0.8);

parameter trbiofuel_sub(t,n) 'Subsidies for traditionnal biofuel';
*https://academic.oup.com/bioscience/article/58/7/646/237138
trbiofuel_sub(t,n) = 1e-8 ;
trbiofuel_sub(t,is_usa(n)) = 2.51e-5 ;
trbiofuel_sub(t,is_brazil(n)) = 2.31e-5 ;

*------------------------------------------------------------------------------
$elseif %phase%=='vars'

* Traditional biofuel conversion cost
MCOST_FUEL.fx('trbiofuel',t,n) = mcost_trbiofuel0 * trbiofuel_costred(t) - trbiofuel_sub(t,n);

* Maximum tradional biofuel consumption of regions
Q_FUEL.up('trbiofuel',tproj,n) = trbiofuel_max(n) * 1.1;
Q_FUEL.up('trbiofuel',tproj,'indonesia') = trbiofuel_max('indonesia') * 5;
Q_FUEL.up('trbiofuel',tproj,'southafrica') = trbiofuel_max('southafrica') * 10;
Q_FUEL.up('trbiofuel',tproj,'usa') = trbiofuel_max('usa')*1.3;

*------------------------------------------------------------------------
$elseif %phase%=='eql'

eq_trbiofuel_lim_%clt%
eq_trbio_subs_%clt%
eq_trbio_qfuel_%clt%

*------------------------------------------------------------------------
$elseif %phase%=='eqs'

* After 2020, production growth cannot increase above 5%/year
eq_trbiofuel_lim_%clt%(t,tp1,n)$((mapn_th1('%clt%')) and year(t) gt 2020) ..
    Q_FUEL('trbiofuel',tp1,n) =l= Q_FUEL('trbiofuel',t,n) * 1.05**(tlen(t)); 

* Trbiofuel subsidy
eq_trbio_subs_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_Y('trbio_sub',t,n) =e= trbiofuel_sub(t,n) * Q_FUEL.l('trbiofuel',t,n);

* Accounting for traditional biofuel use
eq_trbio_qfuel_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_FUEL('trbiofuel',t,n) =g= sum(jfed$(csi('trbiofuel',jfed,t,n)), Q_IN('trbiofuel',jfed,t,n)) + 
                                sum(jbunk, BUNK_FUEL(jbunk,'trbiofuel',t,n));

*------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

trbiofuel_sub
trbiofuel_costred

$endif
