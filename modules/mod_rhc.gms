*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_rhc.gms
* Renewable hydrocarbon fuels technologies
* - PEM: Proton Exchange Membrane
* - SOEC: Solid Oxide Electrolysis Cell
* --enable_rhc=1 : enable the use of RHC fuels
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set fuel / rhc 'renewable hydrocarbons' /;
set s(fuel) / rhc /;
set fuel_own_qfuel(fuel) / rhc /;

set e / 
co2_ccu_rhc # CO2 captured by DAC to produce renewable hydrocarbon fuels
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    co2_dac.co2_ccu_rhc
/;

set jelrhc_soec(j) /eligcc, elnuclear, elwind, elpv, elcsp, elgasccs/;

set map_ices_el_jelrhc_soec(ices_el,jelrhc_soec) /
    ces_elpc.eligcc
    ces_elpb.eligcc
    ces_elgas.elgasccs
    ces_elnuclearback.elnuclear
    ces_elwind.elwind
    ces_elpv.elpv
    ces_elcsp.elcsp
/;

set ices_rhc_soec(ices_el) /
    ces_elpc
    ces_elpb
    ces_elgas
    ces_elnuclearback
    ces_elwind
    ces_elpv
    ces_elcsp
/;

set jelrhc_pem(j) /eligcc, elnuclear, elwind, elpv, elcsp, elgasccs/;

set map_ices_el_jelrhc_pem(ices_el,jelrhc_pem) /
    ces_elpc.eligcc
    ces_elpb.eligcc
    ces_elgas.elgasccs
    ces_elnuclearback.elnuclear
    ces_elwind.elwind
    ces_elpv.elpv
    ces_elcsp.elcsp
/;

set ices_rhc_pem(ices_el) /
    ces_elpc
    ces_elpb
    ces_elgas
    ces_elnuclearback
    ces_elwind
    ces_elpv
    ces_elcsp
/;

set el_out / 
rhc_soec
rhc_pem
/;

set ccy /
rhc
/;

set pclass /
soec
pem
/;

set e / ccu_rhc /;

set j / curt2rhc_pem, curt2rhc_soec /;
set j_stor(j) / curt2rhc_pem, curt2rhc_soec /;
set map_stor_curt(j_stor,curt_type) / curt2rhc_pem.seasonal, curt2rhc_soec.seasonal /;

*------------------------------------------------------------------------------
$elseif %phase%=='include_data'

lifetime('rhc',n) = 20; # Lifetime of a RHC plant [year]

scalar rhc_op_hour /7920/; # operational hours [year]
parameter rhc_delta_en; #constant 
rhc_delta_en = smax(n, depreciation_rate('rhc'));

parameter oem_ft(t) ;
oem_ft(t) = 0.04 ;

scalar c2twhf 'GtC required for 1 TWh fuel';
c2twhf = 0.000304415 / c2co2;

*------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable K_RHC(t,n,pclass) 'Installed capacity of RHC production plants [TW_f]';
loadvarbnd(K_RHC,'(t,n,pclass)',1e-8,0,inf);

positive variable I_RHC(pclass,t,n) 'Yearly investment of RHC production plants [T$]';
loadvarbnd(I_RHC,'(pclass,t,n)',1e-8,1e-10,30);

$if not set enable_rhc I_RHC.up(pclass,t,n) = 1e-10;

positive variable Q_RHC(t,n,pclass);

scalar csi_ft 'Energy efficiency of Fischer Tropsch plant [TWh/TW]' / 0.8 /;

parameter mcost_inv_ft(t,n) ; #Capital costs of Fischer Tropsch plant [T$/TW]
mcost_inv_ft(t,n) = 0.5 ;

*------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_elrhc1_%clt%
eqq_elrhc2_%clt%
eq_depr_krhc_soec_%clt%
eq_depr_krhc_pem_%clt%
eqq_satisfaction_rhc_%clt%
eqq_qrhc_%clt%
eqq_co2_rhc_%clt%
eqq_co2_dac_heat_ccu_rhc_%clt%
eqq_cost_rhc_%clt%
eq_rhc_qfuel%clt%

*------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Compute the electricity needed to produce RHC fuels
eqq_elrhc1_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_RHC(t,n,'pem') =e= (sum(ices_rhc_pem(ices_el), QEL_OUT('rhc_pem',ices_el,t,n)) + Q_EN('curt2rhc_pem',t,n)) * csi_h2('pem',t,n) * csi_ft;

eqq_elrhc2_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_RHC(t,n,'soec') =e= (sum(ices_rhc_soec(ices_el), QEL_OUT('rhc_soec',ices_el,t,n)) + Q_EN('curt2rhc_soec',t,n)) * csi_h2('soec',t,n) * csi_ft;

* Compute the depreciation of production plants and new installation soec
eq_depr_krhc_soec_%clt%(t,tp1,n)$(mapn_th1('%clt%'))..
    K_RHC(tp1,n,'soec') =e= K_RHC(t,n,'soec') * (1 - rhc_delta_en)**tlen(t) +
                     tlen(tp1) * I_RHC('soec',tp1,n) / (mcost_inv_ft(tp1,n) + (MCOST_INV('soec',tp1,n) / csi_h2('soec',t,n)));

* Compute the depreciation of production plants and new installation pem
eq_depr_krhc_pem_%clt%(t,tp1,n)$(mapn_th1('%clt%'))..
    K_RHC(tp1,n,'pem') =e= K_RHC(t,n,'pem') * (1 - rhc_delta_en)**tlen(t) +
                     tlen(tp1) * I_RHC('pem',tp1,n) / (mcost_inv_ft(tp1,n) + (MCOST_INV('pem',tp1,n) / csi_h2('pem',t,n)));

* installed capacity must answers demand
eqq_satisfaction_rhc_%clt%(pclass,t,n)$(mapn_th('%clt%'))..
    Q_RHC(t,n,pclass) =l= K_RHC(t,n,pclass) * rhc_op_hour;

* installed capacity must answers demand
eqq_qrhc_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_FUEL('rhc',t,n) =e= sum(pclass, Q_RHC(t,n,pclass));

* Compute the CO2 needed to produce RHC fuels
eqq_co2_rhc_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_ccu_rhc',t,n) =e= - Q_FUEL('rhc',t,n) * c2twhf;

* Ensure right order
eqq_co2_dac_heat_ccu_rhc_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_ccu_rhc',t,n) =l= Q_EMI('co2_dac_heat_ccu',t,n);

* total costs of RHC production
eqq_cost_rhc_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_Y('rhc',t,n) =e= sum(pclass, I_RHC(pclass,t,n)) + 
                        K_RHC(t,n,'soec') * (mcost_inv_ft(t,n) + MCOST_INV('soec',t,n)) * oem_ft(t) +
                        K_RHC(t,n,'pem') * (mcost_inv_ft(t,n) + MCOST_INV('pem',t,n)) * oem_ft(t);

* Accounting for bunker use
eq_rhc_qfuel%clt%(t,n)$(mapn_th('%clt%'))..
    Q_FUEL('rhc',t,n) =e= sum(jfed$(csi('rhc',jfed,t,n)), Q_IN('rhc',jfed,t,n)) + sum(jbunk, BUNK_FUEL(jbunk,'rhc',t,n));

*------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(K_RHC,'(t,n,pclass)')
tfixvar(Q_RHC,'(t,n,pclass)')
tfix1var(I_RHC,'(pclass,t,n)')

*------------------------------------------------------------------------
$elseif %phase%=='summary_report'

parameter rhc_cost_capex_soec(t,n);
parameter rhc_cost_capex_pem(t,n);
parameter rhc_cost_el_soec(t,n);
parameter rhc_cost_el_pem(t,n);
parameter rhc_cost_dac(t,n);
parameter rhc_cost_soec(t,n);
parameter rhc_cost_pem(t,n);
parameter rhc_cost(t,n);
parameter rhc_soec(t,n);
parameter rhc_pem(t,n);

*------------------------------------------------------------------------------
#lcost_elec

rhc_cost_capex_soec(t,n) = (interest_rate(t,n) + rhc_delta_en + (oem_ft(t))) * 
                           (mcost_inv_ft(t,n) + MCOST_INV.l('soec',t,n)) / rhc_op_hour;
rhc_cost_capex_pem(t,n) = (interest_rate(t,n) + rhc_delta_en + (oem_ft(t))) * 
                          (mcost_inv_ft(t,n) + MCOST_INV.l('pem',t,n)) / rhc_op_hour;

rhc_cost_el_soec(t,n) = lcost_elec_co2(t,n) / (csi_h2('soec',t,n) * csi_ft);
rhc_cost_el_pem(t,n) = lcost_elec_co2(t,n) / (csi_h2('pem',t,n) * csi_ft);

rhc_cost_dac(t,n) = (sum(jdac, MCOST_INV.l(jdac,t,n) / c2co2 *(1+OEM_DAC.l(jdac,t,n)) * 1000 +
                    lcost_elec_co2(t,n) * dac_elec_cons(jdac,t,n) * (1/3.6)* 1000000 +
                    MCOST_FUEL.l('gas',t,n) * dac_therm_cons(jdac,t,n) * (1/3.6) * (10**(6)) )) * c2twhf / 1000 ; 

rhc_cost_soec(t,n) = rhc_cost_capex_soec(t,n) + rhc_cost_el_soec(t,n) + rhc_cost_dac(t,n);
rhc_cost_pem(t,n) = rhc_cost_capex_pem(t,n) + rhc_cost_el_pem(t,n) + rhc_cost_dac(t,n);
rhc_cost(t,n) = div0(rhc_cost_soec(t,n) * Q_RHC.l(t,n,'soec') + rhc_cost_pem(t,n) * Q_RHC.l(t,n,'pem'), Q_FUEL.l('rhc',t,n));

rhc_soec(t,n) = (sum(ices_rhc_soec(ices_el), QEL_OUT.l('rhc_soec',ices_el,t,n)) + Q_EN.l('curt2rhc_soec',t,n)) * csi_h2('soec',t,n) * csi_ft;
rhc_pem(t,n) = (sum(ices_rhc_pem(ices_el), QEL_OUT.l('rhc_pem',ices_el,t,n)) + Q_EN.l('curt2rhc_pem',t,n)) * csi_h2('pem',t,n) * csi_ft;

*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

K_RHC
I_RHC
Q_RHC

csi_ft
mcost_inv_ft
rhc_cost_capex_soec
rhc_cost_capex_pem
rhc_cost_el_soec
rhc_cost_el_pem
rhc_cost_soec
rhc_cost_pem
rhc_cost
rhc_cost_dac
rhc_soec
rhc_pem

$endif
