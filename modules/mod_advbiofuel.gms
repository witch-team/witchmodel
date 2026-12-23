*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_advbiofuel.gms
* Advanced biofuel
* - Require the precedence of mod_landuse
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set fuel / advbiofuel 'Advanced biofuel' /;
set s(fuel) / advbiofuel /;
set fuel_own_qfuel(fuel) / advbiofuel /;

set j 'Energy Technology Sectors' /neladvbio/;

set jreal(j) 'Actual Energy Technology Sectors' /neladvbio/;
set jnel(jreal) 'Non-electrical Actual Energy Technology Sectors' /neladvbio/;
set jfed(jreal) 'Actual Energy Technology Sectors fed by PES' /neladvbio/;
set jnel_ren(jreal) 'Renewable power generation technologies' /neladvbio/;

set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
    nelbio.neladvbio
/;

* Knowledge
set rd(j) 'R & D' / neladvbio/;
set jrd(jreal) / neladvbio/;
set jrd_lbd(jrd) /neladvbio/;

leadrd('neladvbio',n)$(oecd(n)) = yes;
jmcost_inv('neladvbio')         = yes;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

mcost_inv0('neladvbio',t,n) = 0.00035;

* Initial advanced biofuel production
scalar q_en0_back / 1e-6 /;

scalar alp_neladvbio / 0.75 /;

* neladvbio R&D
rd_delta('neladvbio') = 0.05;
krd0('neladvbio',n)   = 0.000478096153846154;
rd_coef('neladvbio','a')    = 1;
rd_coef('neladvbio','b')    = 0.85;
rd_coef('neladvbio','c')    = 0;
rd_coef('neladvbio','lbr')  = -0.15;
rd_coef('neladvbio','lbd')  = -0.06;
rd_coef('neladvbio','wcum0') = 277.777;
rd_time('neladvbio','gap') = 10; # years
rd_time('neladvbio','start') = 2020;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

Q_FUEL.lo('advbiofuel',t,n)$(not tfix(t)) = q_en0_back; 
Q_FUEL.fx('advbiofuel',t,n)$((not tfix(t)) and (year(t) le 2010)) = q_en0_back; 

Q_IN.lo('advbiofuel','neladvbio',t,n)$(not tfix(t)) = q_en0_back;
Q_IN.fx('advbiofuel','neladvbio',t,n)$((not tfix(t)) and (year(t) le 2010)) = q_en0_back;

MCOST_INV.fx('neladvbio',t,n)$((not tfix(t)) and (year(t) lt rd_time('neladvbio','start'))) = mcost_inv0('neladvbio',t,n);
MCOST_FUEL.fx('advbiofuel',t,n)$((not tfix(t)) and (year(t) lt rd_time('neladvbio','start'))) = mcost_inv0('neladvbio',t,n);
MCOST_FUEL.scale('advbiofuel',t,n) = 1e-3;

* No investments in backstop RD for the first 2 periods
loop((t,tp1)$pre(t,tp1),
I_RD.fx('neladvbio',t,n)$((not tfix(tp1)) and (year(t) le 2010)) = 1e-10;
);

* RnD leader also in China, same regions as for battery!
leadrd('neladvbio',n)$battery_leadrd(n) = yes;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_en_lim_advbiofuel_%clt%
eqmcost_fuel_advbiofuel_%clt%
q_advbio_qfuel%clt%
    
*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Equation limiting growth rate of advanced biofuel production between time periods
* The maximum growth rate decreases as production approaches its upper bound
eqq_en_lim_advbiofuel_%clt%(t,tp1,n)$(mapn_th1('%clt%'))..
  Q_FUEL('advbiofuel',tp1,n) - Q_FUEL('advbiofuel',t,n) =l=
             alp_neladvbio * 
             (1 - (Q_FUEL('advbiofuel',tp1,n) / Q_FUEL.up('advbiofuel',tp1,n))) * 
             Q_FUEL('advbiofuel',tp1,n);

* Peculiarity of advbiofuel
eqmcost_fuel_advbiofuel_%clt%(t,n)$(mapn_th('%clt%'))..
  MCOST_FUEL('advbiofuel',t,n) =e= MCOST_INV('neladvbio',t,n); 

* Accounting for bunker use
q_advbio_qfuel%clt%(t,n)$(mapn_th('%clt%'))..
  Q_FUEL('advbiofuel',t,n) =e= sum(jfed$(csi('advbiofuel',jfed,t,n)), Q_IN('advbiofuel',jfed,t,n)) + sum(jbunk, BUNK_FUEL(jbunk,'advbiofuel',t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

loop((t,tp1)$pre(t,tp1),
  wcum('neladvbio',tp1) = wcum('neladvbio',t) + tlen(t) * sum(n, Q_FUEL.l('advbiofuel',t,n));
);

Q_FUEL.up('advbiofuel',t,n)$(not tfix(t)) = Q_FUEL.up('biomass',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Parameters
alp_neladvbio
q_en0_back

$endif
