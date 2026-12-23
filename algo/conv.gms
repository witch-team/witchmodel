*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - algo/conv.gms
* Convergence algorithm
*-------------------------------------------------------------------------------

$set phase %1

*-------------------------------------------------------------------------------
$ifthen.a %phase%=='init'

parameters allerr(run,siter,*) 'error over iteration'
           errtrade(*,t) 'Sum over n of traded quantities';

parameter price_iter(run,siter,*,t)  "Price accross iteration";
parameter delta_price(run,siter,*,t) "Step price";

set clt_infes(clt)      'Infeasible coalitions of the current iteration'
    clt_infes_prev(clt) 'Infeasible coalitions of the previous iteration';
scalar nb_infes_repeat 'Consecutive repeats of the same infeasible coalitions'
    / 0 /;

set mkt(*) 'market collector';
mkt(c_mkt) = yes;
mkt(f_mkt) = yes;

set t_admm(*,t);

set external(*);
external(mkt)=yes;
external(mkt)$(internal(mkt))=no;

trading_t(mkt,t,n)$(tfix(t))=no;

* Period to evaluate the convergence of markets (oil, c_mkt, co2) and negishi weights
set tcheck(t);
tcheck(t) = yes$(not tfix(t) and tproj(t) and year(t) le yeoh and year(t) le 2100);

parameter mbalance(run,siter,*,t)     "Balance of the market"
          trust_region(run,siter,*,t) "Maximal value on the absolute value of step price" ;

* Parameters for the "equilibrium" method
parameter price_eq(run,siter,*,t)     "Price according to the equilibrium algorithm"
          do_price_eq(run,siter,*,t)  "if 1, perform an equilibrium step"
          mprofit(run,siter,*,t,n);

do_price_eq(run,siter,mkt,t)=no;

* Parameters for the bissection method
parameter mbalance_rhs(run,siter,*,t),
          mbalance_lhs(run,siter,*,t),
          price_rhs(run,siter,*,t),
          price_lhs(run,siter,*,t),
          do_bissection(run,siter,*,t);

do_bissection(run,siter,mkt,t) = no;

parameter m_consumption(t,clt);
parameter m_eqq_cc(t,tp1,n),
          m_eq_mkt_clearing(*,t,clt),
          m_eq_mkt_clearing_oil(t,clt),
          m_eq_mkt_clearing_nip(*,t,clt);

* initialization
m_eq_mkt_clearing_oil(t,clt) = 0;
m_eq_mkt_clearing_nip(c_mkt,t,clt) = 0;

* Set default values if starting values are zeros
loop((c_mkt,t)$((not tfix(t)) and (sum(n$trading_t(c_mkt,t,n),1)>0) and (CPRICE.l(c_mkt,t)) eq 0),
  CPRICE.l(c_mkt,t) = 30 * (1 + 0.03)**(year(t) - 2020) * c2co2 * 1e-3; 
);
loop((f_mkt,t)$((not tfix(t)) and (sum(n$trading_t(f_mkt,t,n),1)>0) and (FPRICE.l(f_mkt,t)) eq 0),
  FPRICE.l(f_mkt,t) = 1e-5;
);

* Define default trust_region
trust_region(run,siter, c_mkt, t) = 0.15 * CPRICE.l(c_mkt, t);
trust_region(run,siter, f_mkt, t) = 0.15 * FPRICE.l(f_mkt, t);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='internal_markets'

* delta price is equal to the dual of the market clearing equation
* Oil Market
if(internal('oil'),

$batinclude 'algo/get_marginal' eqq_cc (t,tp1,n) regional %coalitions%
$batinclude 'algo/get_marginal' eq_mkt_clearing_oil (t,clt) coalitional %coalitions%

m_consumption(t,clt) = sum((n,tp1)$mapn_th1_last(clt),m_eqq_cc(t,tp1,n))/sum(n$map_clt_n(clt,n),1);
delta_price(run,siter,'oil',t)$(not tfix(t)) = (sum(clt$internal_clt('oil',clt),m_eq_mkt_clearing_oil(t,clt)/m_consumption(t,clt)))$(smin(clt$internal_clt('oil',clt),m_consumption(t,clt)) gt eps);

);
* Permit Markets
loop(c_mkt$internal(c_mkt),

$batinclude 'algo/get_marginal' eqq_cc (t,tp1,n) regional %coalitions%
$batinclude 'algo/get_marginal' eq_mkt_clearing_nip (c_mkt,t,clt) coalitional %coalitions%

m_consumption(t,clt) = sum((n,tp1)$mapn_th1_last(clt),m_eqq_cc(t,tp1,n))/sum(n$map_clt_n(clt,n),1);
delta_price(run,siter,c_mkt,t)$(not tfix(t)) = (sum(clt$internal_clt(c_mkt,clt),m_eq_mkt_clearing_nip(c_mkt,t,clt)/m_consumption(t,clt)))$(smin(clt$internal_clt(c_mkt,clt),m_consumption(t,clt)) gt eps);

);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='check_convergence'

* Relative variation in investments
* expressed in terms of [% of current total investment].
allerr(run,siter,'inv') = 100 * sum((t,n)$(tcheck(t)),
                              abs(I.l('fg',t,n)-LAST_I.l('fg',t,n)) +
                              sum(jinv, abs(I_EN.l(jinv,t,n)-LAST_I_EN.l(jinv,t,n))) +
                              sum(rd, abs(I_RD.l(rd,t,n)-LAST_I_RD.l(rd,t,n))) +
                              sum(extract(f), abs(I_OUT.l(f,t,n)-LAST_I_OUT.l(f,t,n)))
                              ) /
                            sum((t,n)$(tcheck(t)),
                              I.l('fg',t,n) +
                              sum(rd,I_RD.l(rd,t,n)) * rd_crowd_out +
                              sum(jinv, I_EN.l(jinv,t,n)) +
                              sum(extract(f), I_OUT.l(f,t,n))
                              );

* Variation in COST_FUEL
* expressed in terms of [% of total level of consumption].
allerr(run,siter,'pes') = 100 * sum((t,f,n)$(tcheck(t)), abs(COST_FUEL.l(f,t,n)-LAST_COST_FUEL.l(f,t,n))) / sum((t,n)$(tcheck(t)),Q.l('CC',t,n));

* External markets [market between coalitions]
* Variation in cost of oil
* expressed in terms of [% of total level of consumption].
errtrade('oil',tcheck(t)) = sum(n$trading_t('oil',t,n), Q_FUEL.l('oil',t,n) + sum(jbunk,BUNK_FUEL.l(jbunk,'oil',t,n)) - Q_OUT.l('oil',t,n));
allerr(run,siter,'oil')$(external('oil')) = 100 * sum(tcheck(t)$(sum(n$(trading_t('oil',t,n)),1)>0),
                                                 abs(errtrade('oil',t)) * FPRICE.l('oil',t)
                                                 ) / (sum((tcheck(t),n)$(trading_t('oil',t,n)),Q.l('CC',t,n)) + 1e-5);

* Variation in cost of nip
* expressed in terms of [% of total level of consumption].
errtrade(c_mkt,tcheck(t)) = sum(n$trading_t(c_mkt,t,n), Q_EMI.l(c_mkt,t,n));
allerr(run,siter,c_mkt)$(external(c_mkt)) = 100 * sum(tcheck(t)$(sum(n$(trading_t(c_mkt,t,n)),1)>0),
                                                 abs(errtrade(c_mkt,t)) * CPRICE.l(c_mkt,t)
                                                 ) / (sum((tcheck(t),n)$(trading_t(c_mkt,t,n)),Q.l('CC',t,n)) + 1e-5);

* Internal markets [market within coalition]
* Price variation
* expressed in terms of [% of world price].
allerr(run,siter,c_mkt)$(internal(c_mkt)) = 100 * sum(tcheck(t)$(sum(n$(trading_t(c_mkt,t,n)),1)>0), div0(abs(delta_price(run,siter,c_mkt,t)),CPRICE.l(c_mkt,t)));
allerr(run,siter,f_mkt)$(internal(f_mkt)) = 100 * sum(tcheck(t)$(sum(n$(trading_t(f_mkt,t,n)),1)>0), div0(abs(delta_price(run,siter,f_mkt,t)),FPRICE.l(f_mkt,t)));

* Excess permits of CO2 [GtCe]
if(sum((c_mkt,t,n)$(trading_t(c_mkt,t,n) and tcheck(t)),1),
  allerr(run,siter, 'co2') = sum((tcheck(t),c_mkt), abs(errtrade(c_mkt,t))) /
                             sum((tcheck(t),c_mkt)$(sum(n$trading_t(c_mkt,t,n),1) > 0),1);
);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='external_markets'

price_iter(run,siter,f_mkt, t) = FPRICE.l(f_mkt, t);
price_iter(run,siter,c_mkt, t) = CPRICE.l(c_mkt, t);

* External markets [market between coalitions]
mprofit(run,siter, 'oil', t,n)$(trading_t('oil', t, n)) = -(Q_FUEL.l('oil',t,n) - Q_OUT.l('oil',t,n)) * FPRICE.l('oil',t);
mprofit(run,siter, c_mkt, t,n)$(trading_t(c_mkt, t, n)) = -Q_EMI.l(c_mkt,t,n) * CPRICE.l(c_mkt,t);

mbalance(run,siter, 'oil', t) = sum(n$trading_t('oil',t,n), Q_FUEL.l('oil',t,n) - Q_OUT.l('oil',t,n));
mbalance(run,siter, c_mkt, t) = sum(n$trading_t(c_mkt,t,n), Q_EMI.l(c_mkt,t,n));

price_eq(run,siter, c_mkt, t)$(external(c_mkt) and all_optimal(run,siter) and (sum(n$trading_t(c_mkt,t,n),1) gt 0) ) = CPRICE.l(c_mkt,t) * sum(n$trading_t(c_mkt,t,n), Q.l('CC',t,n) - mprofit(run,siter,c_mkt,t,n))/sum(n$trading_t(c_mkt,t,n), Q.l('CC',t,n));
price_eq(run,siter, f_mkt, t)$(external(f_mkt) and all_optimal(run,siter) and (sum(n$trading_t(f_mkt,t,n),1) gt 0) ) = FPRICE.l(f_mkt,t) * sum(n$trading_t(f_mkt,t,n), Q.l('CC',t,n) - mprofit(run,siter,f_mkt,t,n))/sum(n$trading_t(f_mkt,t,n), Q.l('CC',t,n));

*-------------------------------------------------------------------------------
$elseif.a %phase%=='update_price'

* Update fuel price
loop(f_mkt,
  if ( (ord(siter) eq 1) and external(f_mkt),
    FPRICE.l(f_mkt,t)$(do_price_eq(run,siter,f_mkt,t) and (not tfix(t)) and sum(n,trading_t(f_mkt,t,n))) = FPRICE.l(f_mkt,t) + delta_price(run,siter,f_mkt,t);
    FPRICE.l(f_mkt,t)$((not do_price_eq(run,siter,f_mkt,t)) and (not tfix(t)) and sum(n,trading_t(f_mkt,t,n)))= price_iter(run,siter,f_mkt,t)+sign(mbalance(run,siter,f_mkt,t))*0.05*price_iter(run,siter,f_mkt,t);
    trust_region(run,siter,f_mkt,t)$(not tfix(t)) = abs(0.05 * price_iter(run,siter,f_mkt,t));
  else
    FPRICE.l(f_mkt,t)$(not tfix(t) and sum(n,trading_t(f_mkt,t,n))) = price_iter(run,siter,f_mkt,t) + delta_price(run,siter,f_mkt,t);
    # Over-relaxation to avoid price oscillations
    #FPRICE.l(f_mkt,t) = 0.80 * FPRICE.l(f_mkt,t) + (1 - 0.20) * price_iter(run,siter,f_mkt,t));
  );
  FPRICE.l(f_mkt,t)$((sum(n$trading_t(f_mkt,t,n),1) eq 0) and (not tcalib(t)) and (not tfix(t))) = 0;
  price_iter(run,siter + 1,f_mkt,t) = FPRICE.l(f_mkt,t);
);

* Update permit price
loop(c_mkt,
  if ( (ord(siter) eq 1) and external(c_mkt),
    CPRICE.l(c_mkt,t)$(do_price_eq(run,siter,c_mkt,t) and (not tfix(t))) = CPRICE.l(c_mkt,t) + delta_price(run,siter,c_mkt,t);
    CPRICE.l(c_mkt,t)$((not do_price_eq(run,siter,c_mkt,t)) and (not tfix(t)))= price_iter(run,siter,c_mkt,t)+sign(mbalance(run,siter,c_mkt,t))*0.05*price_iter(run,siter,c_mkt,t);
    trust_region(run,siter,c_mkt,t)$(not tfix(t)) = abs(0.05 * price_iter(run,siter,c_mkt,t));
  else
    CPRICE.l(c_mkt,t)$(not tfix(t)) = price_iter(run,siter,c_mkt,t) + delta_price(run,siter,c_mkt,t);
  );
  CPRICE.l(c_mkt,t)$((sum(n$trading_t(c_mkt,t,n),1) eq 0) and (not tfix(t))) = 0;
  price_iter(run,siter+1,c_mkt,t) = CPRICE.l(c_mkt,t);
);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='check_stuck'

* Abort when the same coalitions stay infeasible. Count the iterations in
* which the set of infeasible coalitions is non-empty and equal to the
* previous iteration's, and abort after %max_infes_repeat% of them
* (--max_infes_repeat).
* The last iterate stays in all_data_temp_%nameout%.gdx (report gdxtemp).
* No results file is written, so the runs that read it (a make chain) do
* not start.
clt_infes(clt) = yes$(solrep(clt,'modelstat') eq %modelStat.infeasible%
    or solrep(clt,'modelstat') eq %modelStat.locallyInfeasible%
    or solrep(clt,'modelstat') eq %modelStat.intermediateInfeasible%);
if(ord(siter) eq 1,
  clt_infes_prev(clt) = no;
  nb_infes_repeat = 0;
);
if((card(clt_infes) gt 0)
    and (sum(clt$(clt_infes(clt) xor clt_infes_prev(clt)), 1) eq 0),
  nb_infes_repeat = nb_infes_repeat + 1;
else
  nb_infes_repeat = 0;
);
clt_infes_prev(clt) = clt_infes(clt);

if(nb_infes_repeat ge %max_infes_repeat%,
  put errdat;
  put '> Aborted: the same ', card(clt_infes):0:0,
      ' coalition(s) infeasible in ', (nb_infes_repeat + 1):0:0,
      ' consecutive iterations' /;
  loop(clt_infes(clt), put '>   ', clt.tl /;);
  putclose errdat;
  abort 'Same coalitions infeasible in consecutive iterations, see errors file';
);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='gdx_items'

all_feasible
all_optimal
nb_clt_infes
nb_clt_noopt
nb_tot_infes
allerr
allinfoiter
delta_price
errtrade
infoiter
irep
iterrep
m_consumption
mbalance
mprofit
price_iter
solrep
tcheck
timer
trust_region

$endif.a

$if set negishi $batinclude algo/conv_negishi %phase%
$batinclude algo/conv_%algo% %phase%
