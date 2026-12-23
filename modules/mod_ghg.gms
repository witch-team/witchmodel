*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_ghg.gms
* GHG module
* - CH4 FFI + CH4 waste + CH4 open fires
* - N2O FFI + N2O waste + N2O open fires
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set e /ch4, n2o,          # Total
       ch4_ffi, n2o_ffi,  # Fossil fuel and Industry processes and Extraction
       ch4_coal, ch4_oil, ch4_gas,  # FFI subsectors
       n2o_tra, n2o_aap, n2o_nap, n2o_offi,  # FFI subsectors
       ch4_wst, n2o_wst,  # Waste
       ch4_ldf, ch4_sew,  # Waste subsectors
       ch4_ofr, n2o_ofr   # Open Fires
      /;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    ch4.(ch4_ffi,ch4_wst)
    ch4_ffi.(ch4_coal,ch4_oil,ch4_gas)
    ch4_wst.(ch4_ldf,ch4_sew)
    n2o.(n2o_ffi,n2o_wst)
    n2o_ffi.(n2o_tra,n2o_offi,n2o_aap,n2o_nap)
    kghg.(co2,ch4,n2o)
/;

set ghg(e) 'Greenhouse Gases' /
     ch4, n2o
/;

set e_tax(e) 'Taxed emissions' /
    ch4_ffi, n2o_ffi,  # Fossil fuel and Industry processes and Extraction
    ch4_wst, n2o_wst   # Waste
/;

set enrg(e) 'emissions from the energy sector (including trasport) IPCC categories 1A/B' /
   ch4_coal
   ch4_oil
   ch4_gas
   n2o_tra
/;

set industry(e) 'emissions from the industry sector, IPCC category 2' /
   n2o_aap
   n2o_nap /; 

set waste(e) 'waste emissions' /
    n2o_wst, ch4_wst, ch4_ldf, ch4_sew
/;

set efire(e) 'Open fires emissions' /
    ch4_ofr, n2o_ofr
/;

set enomac(e) 'Emissions without MAC curves' / n2o_offi, ch4_ofr, n2o_ofr /;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_validation'
parameter q_emi_valid_ghg;
$loaddc q_emi_valid_ghg=q_emi_valid_ceds
$gdxin

$gdxin '%datapath%data_mod_ghg'

parameter emi_ghg_hist(e,t,n) 'Historical emissions EDGAR v4.2 (2005,2010) [GtCe]';
$loaddc emi_ghg_hist

parameter ghg_baseline(e,t,n);

* Waste emissions baseline
parameter waste_emi_alpha(waste,n) 'region-dependen alpha coefficient to project waste emissions';
parameter waste_emi_beta(waste) 'beta coefficient to project waste emissions';

* FFI emission factors
parameter emi_fac(e,j) 'Technology specific emission factors [Tg/PJ]';
$load emi_fac

parameters emi_ffac0(e,f,n), emi_ffac(e,f,t,n) 'Fuel-region specific emission factors [Tg/PJ]';
$loaddc emi_ffac0

scalar emi_ch4_tp 'annual rate of decreasing emission leakage [%]' / 0.5 /;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

waste_emi_beta('ch4_wst') = 0.1022529;
waste_emi_beta('ch4_sew') = 0.1022529;
waste_emi_beta('ch4_ldf') = 0.1022529;
waste_emi_beta('n2o_wst') = 0.08610055;

* compute alpha to match 2020 regional emissions
waste_emi_alpha(waste,n) = log(valuein(2020, q_emi_valid_ghg(waste,tt,n)) / 
                               valuein(2020, l(tt,n))) - 
                           waste_emi_beta(waste) * log(valuein(2020, ykali(tt,n)) / 
                                                       valuein(2020, l(tt,n)));
ghg_baseline(waste,t,n)$(year(t) le 2020) = q_emi_valid_ghg(waste,t,n);
ghg_baseline(waste,t,n)$(year(t) > 2020) = l(t,n) * exp( waste_emi_alpha(waste,n) +
                                                         waste_emi_beta(waste) * log(ykali(t,n)/l(t,n))
                                                        );

* keep constant fraction split of waste emissions across sectors in future baselines
ghg_baseline("ch4_sew",t,n)$(year(t) > 2020) = ghg_baseline("ch4_wst",t,n) * valuein(2020, q_emi_valid_ghg("ch4_sew",tt,n))  / valuein(2020, q_emi_valid_ghg("ch4_wst",tt,n));
ghg_baseline("ch4_ldf",t,n)$(year(t) > 2020) = ghg_baseline("ch4_wst",t,n) * valuein(2020, q_emi_valid_ghg("ch4_ldf",tt,n))  / valuein(2020, q_emi_valid_ghg("ch4_wst",tt,n));

emi_ffac('ch4_ffi',f,t,n) = emi_ffac0('ch4_ffi',f,n);
emi_ffac('ch4_ffi',f,t,n)$(year(t) > 2005) = emi_ffac0('ch4_ffi',f,n) * power(1 - (emi_ch4_tp / 100), year(t) - 2005);

* Historical data emission EDGAR v4.2 [GtCe/year]
ghg_baseline(efire,t,n)$(year(t) le 2010) = emi_ghg_hist(efire,t,n);
ghg_baseline(efire,t,n)$(year(t) > 2010) = valuein(2010,emi_ghg_hist(efire,tt,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

Q_EMI.lo(waste,t,n) = 0;
Q_EMI.lo(enrg,t,n) = 0;

* Historical data emission CEDS [GtCe/year]
Q_EMI.fx(waste,t,n)$(year(t) le 2020 and not sameas(waste,"ch4_wst")) = q_emi_valid_ghg(waste,t,n); #exclude "top" node of waste to avoid infeasibility in emitree equation
Q_EMI.fx(enrg,t,n)$(year(t) le 2020)  = q_emi_valid_ghg(enrg,t,n);
Q_EMI.fx(industry,t,n)$(year(t) le 2020)  = q_emi_valid_ghg(industry,t,n);
Q_EMI.fx(enomac,t,n)$(year(t) le 2020)  = q_emi_valid_ghg(enomac,t,n);
Q_EMI.fx("ch4_coal",t,n)$(year(t) le 2020)  = q_emi_valid_ghg("ch4_ffi",t,n) * (emi_ffac('ch4_ffi','coal',t,n) * q_fuel_valid_weo('coal',t,n)) / (emi_ffac('ch4_ffi','coal',t,n) * q_fuel_valid_weo('coal',t,n) + emi_ffac('ch4_ffi','oil',t,n) * q_fuel_valid_weo('oil',t,n) + emi_ffac('ch4_ffi','gas',t,n) * q_fuel_valid_weo('gas',t,n));
Q_EMI.fx("ch4_oil",t,n)$(year(t) le 2020)  = q_emi_valid_ghg("ch4_ffi",t,n) * (emi_ffac('ch4_ffi','oil',t,n) * q_fuel_valid_weo('oil',t,n)) / (emi_ffac('ch4_ffi','coal',t,n) * q_fuel_valid_weo('coal',t,n) + emi_ffac('ch4_ffi','oil',t,n) * q_fuel_valid_weo('oil',t,n) + emi_ffac('ch4_ffi','gas',t,n) * q_fuel_valid_weo('gas',t,n));
Q_EMI.fx("ch4_gas",t,n)$(year(t) le 2020)  = q_emi_valid_ghg("ch4_ffi",t,n) * (emi_ffac('ch4_ffi','gas',t,n) * q_fuel_valid_weo('gas',t,n)) / (emi_ffac('ch4_ffi','coal',t,n) * q_fuel_valid_weo('coal',t,n) + emi_ffac('ch4_ffi','oil',t,n) * q_fuel_valid_weo('oil',t,n) + emi_ffac('ch4_ffi','gas',t,n) * q_fuel_valid_weo('gas',t,n));

* Historical data emission CEDS [GtCe/year]
BAU_Q_EMI.fx(enrg,t,n)$(year(t) le 2020) = Q_EMI.l(enrg,t,n);
BAU_Q_EMI.fx(waste,t,n)$(year(t) le 2020) = Q_EMI.l(waste,t,n);
* Ensure baseline emissions are equal to exogenous assumptions
BAU_Q_EMI.fx(waste,t,n) = ghg_baseline(waste,t,n);
BAU_Q_EMI.fx(efire,t,n) = ghg_baseline(efire,t,n);
BAU_Q_EMI.fx(industry,t,n) = ghg_baseline(industry,t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_emi_ghg_%clt%
eqq_emi_ghg_enomac_%clt%
eqq_emi_n2o_offi_%clt%
eqq_emi_n2o_tra_%clt%
eqq_emi_ch4_coal_%clt%
eqq_emi_ch4_gas_%clt%
eqq_emi_ch4_oil_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* final emissions
eqq_emi_ghg_%clt%(emac,t,n)$(mapn_th('%clt%') and (year(t) gt 2020))..
                Q_EMI(emac,t,n) =e= BAU_Q_EMI(emac,t,n) - Q_EMI_ABAT(emac,t,n);

eqq_emi_ghg_enomac_%clt%(enomac,t,n)$(mapn_th('%clt%') and (year(t) gt 2020))..
                Q_EMI(enomac,t,n) =e= BAU_Q_EMI(enomac,t,n);

* n2o FFI
eqq_emi_n2o_tra_%clt%(t,n)$(mapn_th('%clt%') and (year(t) > 2020))..
  BAU_Q_EMI('n2o_tra',t,n) =e= div0( (emi_fac('n2o_ffi','ldv_oil') * sum(jfed$ldv_qact('oil',jfed), Q_IN('oil',jfed,t,n)) +
                        emi_fac('n2o_ffi','neltrbiomass') * sum((fuel,jfed)$(ldv_qact(fuel,jfed) and (sameas(fuel,'trbiofuel') or sameas(fuel,'advbiofuel'))), Q_IN(fuel,jfed,t,n)) +
                        emi_fac('n2o_ffi','frt_oil') * sum(jfed$frt_qact('oil',jfed), Q_IN('oil',jfed,t,n)) +
                        emi_fac('n2o_ffi','frt_biomass') *sum((fuel,jfed)$(frt_qact(fuel,jfed) and (sameas(fuel,'trbiofuel') or sameas(fuel,'advbiofuel'))), Q_IN(fuel,jfed,t,n) )
                        ) * smax(tt$(year(tt) eq 2020), q_emi_valid_ghg('n2o_tra',tt,n) ), 
                      smax(tt$(year(tt) eq 2020),
                        emi_fac('n2o_ffi','ldv_oil') * sum(jfed$ldv_qact('oil',jfed), Q_IN.l('oil',jfed,tt,n)) +
                        emi_fac('n2o_ffi','ldv_biomass') * sum((fuel,jfed)$(ldv_qact(fuel,jfed) and (sameas(fuel,'trbiofuel') or sameas(fuel,'advbiofuel'))), Q_IN.l(fuel,jfed,tt,n)) +
                        emi_fac('n2o_ffi','frt_oil') * sum(jfed$frt_qact('oil',jfed), Q_IN.l('oil',jfed,tt,n)) +
                        emi_fac('n2o_ffi','frt_biomass') * sum((fuel,jfed)$(frt_qact(fuel,jfed) and (sameas(fuel,'trbiofuel') or sameas(fuel,'advbiofuel'))), Q_IN.l(fuel,jfed,tt,n)) ) );


eqq_emi_n2o_offi_%clt%(t,n)$(mapn_th('%clt%') and (year(t) > 2020))..
BAU_Q_EMI('n2o_offi',t,n) =e= div0( (emi_fac('n2o_ffi','elpc') * sumjchild(Q_IN('coal',jfed,t,n),jfed,'elpc') +
                        emi_fac('n2o_ffi','elpb') * sumjchild(Q_IN('biomass',jfed,t,n),jfed,'elpb') +
                        emi_fac('n2o_ffi','elcigcc') * Q_IN('coal','elcigcc',t,n) +
                        emi_fac('n2o_ffi','elpc_ccs') * Q_IN('coal','elpc_ccs',t,n) +
                        emi_fac('n2o_ffi','elpc_oxy') * Q_IN('coal','elpc_oxy',t,n) +
                        emi_fac('n2o_ffi','elbigcc') * Q_IN('biomass','elbigcc',t,n) +
                        emi_fac('n2o_ffi','eloil') * sum(jfed$(csi('oil',jfed,t,n) and xiny(jfed,jel)), Q_IN('oil',jfed,t,n)) +
                        emi_fac('n2o_ffi','elgas') * sum(jfed$(csi('gas',jfed,t,n) and xiny(jfed,jel)), Q_IN('gas',jfed,t,n)) +
                        emi_fac('n2o_ffi','nelgas') * Q_IN('gas','nelgas',t,n) +
                        emi_fac('n2o_ffi','nelcoal') * Q_IN('coal','nelcoaltr',t,n) +
                        emi_fac('n2o_ffi','neloil') * Q_IN('oil','neloil',t,n)   +
                        emi_fac('n2o_ffi','neltrbiofuel') * Q_IN('trbiofuel','neltrbiofuel',t,n) +
                        emi_fac('n2o_ffi','neltrbiomass') * Q_IN('trbiomass','neltrbiomass',t,n) )
                       * smax(tt$(year(tt) eq 2020), q_emi_valid_ghg('n2o_offi',tt,n) ), 
                      smax(tt$(year(tt) eq 2020),                      
                      emi_fac('n2o_ffi','elpc') * sumjchild(Q_IN.l('coal',jfed,tt,n),jfed,'elpc') +
                        emi_fac('n2o_ffi','elpb') * sumjchild(Q_IN.l('biomass',jfed,tt,n),jfed,'elpb') +
                        emi_fac('n2o_ffi','elcigcc') * Q_IN.l('coal','elcigcc',tt,n) +
                        emi_fac('n2o_ffi','elpc_ccs') * Q_IN.l('coal','elpc_ccs',tt,n) +
                        emi_fac('n2o_ffi','elpc_oxy') * Q_IN.l('coal','elpc_oxy',tt,n) +
                        emi_fac('n2o_ffi','elbigcc') * Q_IN.l('biomass','elbigcc',tt,n) +
                        emi_fac('n2o_ffi','eloil') * sum(jfed$(csi('oil',jfed,tt,n) and xiny(jfed,jel)), Q_IN.l('oil',jfed,tt,n)) +
                        emi_fac('n2o_ffi','elgas') * sum(jfed$(csi('gas',jfed,tt,n) and xiny(jfed,jel)), Q_IN.l('gas',jfed,tt,n)) +
                        emi_fac('n2o_ffi','nelgas') * Q_IN.l('gas','nelgas',tt,n) +
                        emi_fac('n2o_ffi','nelcoal') * Q_IN.l('coal','nelcoaltr',tt,n) +
                        emi_fac('n2o_ffi','neloil') * Q_IN.l('oil','neloil',tt,n) +
                        emi_fac('n2o_ffi','neltrbiofuel') * Q_IN.l('trbiofuel','neltrbiofuel',tt,n) +
                        emi_fac('n2o_ffi','neltrbiomass') * Q_IN.l('trbiomass','neltrbiomass',tt,n)) );


* ch4 coal
eqq_emi_ch4_gas_%clt%(t,n)$(mapn_th('%clt%') and (year(t) > 2020))..
  BAU_Q_EMI('ch4_coal',t,n) =e= div0((
$if set nocoaltrade           emi_ffac('ch4_ffi','coal',t,n) * Q_FUEL('coal',t,n) 
$if not set nocoaltrade       emi_ffac('ch4_ffi','coal',t,n) * Q_OUT('coal',t,n) 
                            ) * smax(tt$(year(tt) eq 2020), q_emi_valid_ghg('ch4_ffi',tt,n)) ,
                           smax(tt$(year(tt) eq 2020), 
$if set nocoaltrade          emi_ffac('ch4_ffi','coal',tt,n) * Q_FUEL.l('coal',tt,n) +
$if not set nocoaltrade      emi_ffac('ch4_ffi','coal',tt,n) * Q_OUT.l('coal',tt,n) +
$if set nogastrade           emi_ffac('ch4_ffi','gas',tt,n) * Q_FUEL.l('gas',tt,n) +
$if not set nogastrade       emi_ffac('ch4_ffi','gas',tt,n) * Q_OUT.l('gas',tt,n) +
                             emi_ffac('ch4_ffi','oil',t,n) * Q_FUEL.l('oil',t,n) 
                            ));

* ch4 gas
eqq_emi_ch4_coal_%clt%(t,n)$(mapn_th('%clt%') and (year(t) > 2020))..
  BAU_Q_EMI('ch4_gas',t,n) =e= div0(( 
$if set nogastrade           emi_ffac('ch4_ffi','gas',t,n) * Q_FUEL('gas',t,n) 
$if not set nogastrade       emi_ffac('ch4_ffi','gas',t,n) * Q_OUT('gas',t,n) 
                            ) * smax(tt$(year(tt) eq 2020), q_emi_valid_ghg('ch4_ffi',tt,n)) ,
                           smax(tt$(year(tt) eq 2020), 
$if set nocoaltrade          emi_ffac('ch4_ffi','coal',tt,n) * Q_FUEL.l('coal',tt,n) +
$if not set nocoaltrade      emi_ffac('ch4_ffi','coal',tt,n) * Q_OUT.l('coal',tt,n) +
$if set nogastrade           emi_ffac('ch4_ffi','gas',tt,n) * Q_FUEL.l('gas',tt,n) +
$if not set nogastrade       emi_ffac('ch4_ffi','gas',tt,n) * Q_OUT.l('gas',tt,n) +
                             emi_ffac('ch4_ffi','oil',t,n) * Q_FUEL.l('oil',t,n) 
                            ));

* ch4 oil
eqq_emi_ch4_oil_%clt%(t,n)$(mapn_th('%clt%') and (year(t) > 2020))..
  BAU_Q_EMI('ch4_oil',t,n) =e= div0(( emi_ffac('ch4_ffi','oil',t,n) * Q_FUEL('oil',t,n) 
                            ) * smax(tt$(year(tt) eq 2020), q_emi_valid_ghg('ch4_ffi',tt,n)) ,
                           smax(tt$(year(tt) eq 2020), 
$if set nocoaltrade          emi_ffac('ch4_ffi','coal',tt,n) * Q_FUEL.l('coal',tt,n) +
$if not set nocoaltrade      emi_ffac('ch4_ffi','coal',tt,n) * Q_OUT.l('coal',tt,n) +
$if set nogastrade           emi_ffac('ch4_ffi','gas',tt,n) * Q_FUEL.l('gas',tt,n) +
$if not set nogastrade       emi_ffac('ch4_ffi','gas',tt,n) * Q_OUT.l('gas',tt,n) +
                             emi_ffac('ch4_ffi','oil',t,n) * Q_FUEL.l('oil',t,n) 
                            ));


*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

waste_emi_alpha
waste_emi_beta
emi_fac
emi_ffac

BAU_Q_EMI

$endif
