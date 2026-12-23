*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_ccs.gms
* Carbon Capture and Sequestration (CCS) Module
*
* This module handles CCS technologies, storage, and leakage:
* - Power plant CCS technologies (IGCC, oxyfuel, post-combustion)
* - CO2 storage in geological formations (oil/gas fields, aquifers, EOR)
* - Learning curves for CCS technologies
* - Transport and storage costs
* - CO2 leakage from storage sites
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Assumption for leakage in % per year --leak_input=0.0001
$setglobal leak_input 0

* Value estimates to consider (low,best,high)
$setglobal ccs_stor_cost 'best'
$setglobal ccs_stor_cap_max 'best'

*-------------------------------------------------------------------------------

$elseif %phase%=='sets'

* Emission types related to CCS
set e /
    ccs           # Total CO2 sequestered through CCS
    co2_ccs_leak  # CO2 leakage from CCS storage sites over time
    co2_plant_ccs # CO2 captured and sequestered from power plants and industrial facilities
/;

* Define relationships between emission types
set map_e(e,ee) 'Mapping of CCS emission flows' /
    co2.co2_ccs_leak           # Leaked CO2 contributes to total CO2 emissions
    ccs.co2_plant_ccs          # Plant CCS contributes to total sequestered CO2
    co2_ffi_ccs.co2_plant_ccs  # Plant CCS is part of fossil fuel industry CCS
/;

* Emission sinks from CCS
set sink(e) 'CO2 sinks from CCS' /
    co2_plant_ccs  # CO2 sequestered from plants counts as a sink
/;

* CCS power generation technologies
set jccs(jfed) 'Power plant technologies with CCS capabilities' /
    elcigcc    # Integrated gasification combined cycle with CCS
    elbigcc    # Biomass IGCC with CCS
    elgasccs   # Natural gas with CCS
    elpc_ccs   # Pulverized coal with post-combustion CCS
    elpc_oxy   # Pulverized coal with oxyfuel CCS
/;

* Emissions with associated costs
set cce(e) 'Emission types that incur costs' /
    co2_plant_ccs  # Cost of capturing and storing CO2 from plants
/;

* Technologies with learning-by-doing cost reductions
set jlccs(jinv) 'CCS technologies subject to learning curves' /
    elcigcc    # IGCC learning
    elbigcc    # Bio-IGCC learning  
    elgasccs   # Gas CCS learning
    elpc_ccs   # Post-combustion learning
    elpc_oxy   # Oxyfuel learning
/;

* Self-reference for CCS learning technologies
alias(jlccs,jllccs);

* -- Carbon Storage Options -- *
set ccs_stor 'CO2 Storage Technology Types' /
    aqui_on         'Onshore Saline Aquifer Storage'
    aqui_off        'Offshore Saline Aquifer Storage'
    oil_gas_no_eor_on   'Onshore Oil/Gas Field Storage (Non-EOR)'
    oil_gas_no_eor_off  'Offshore Oil/Gas Field Storage (Non-EOR)' 
    eor_on          'Onshore Enhanced Oil Recovery'
    eor_off         'Offshore Enhanced Oil Recovery'
    ecbm            'Enhanced Coal Bed Methane Recovery'
/;

set ccs_stor_aqui(ccs_stor) 'Aquifer Storage Options' /
    aqui_on         'Onshore Aquifer'
    aqui_off        'Offshore Aquifer'
/;

set ccs_stor_og_eor 'Oil & Gas Storage Including EOR' /
    oil_gas_on      'All Onshore Oil/Gas Storage'
    oil_gas_off     'All Offshore Oil/Gas Storage'
/;

set ccs_stor_og(ccs_stor) 'Oil & Gas Storage Excluding EOR' /
    oil_gas_no_eor_on   'Onshore Non-EOR Storage'
    oil_gas_no_eor_off  'Offshore Non-EOR Storage'
/;

set ccs_stor_eor(ccs_stor) 'Enhanced Oil Recovery Options' /
    eor_on          'Onshore EOR'
    eor_off         'Offshore EOR'
/;

set ccs_stor_estim 'Storage Capacity Estimation Cases' /
    low             'Conservative Estimate'
    best            'Best Estimate'
    high            'Optimistic Estimate'
/;

set ccs_stor_dist_cat 'Storage Location Categories' /
    aquif       'Saline Aquifers'
    oil_gas_on  'Onshore Oil/Gas Fields'
    oil_gas_off 'Offshore Oil/Gas Fields'
    coal_beds   'Coal Bed Storage'
/;

* Mapping between storage types
set map_ccs_stor_og(ccs_stor_og,ccs_stor_og_eor,ccs_stor_eor) 'Links Non-EOR to Total Oil/Gas Storage' /
    oil_gas_no_eor_on.oil_gas_on.eor_on
    oil_gas_no_eor_off.oil_gas_off.eor_off
/;

set map_ccs_stor_eor(ccs_stor_eor,ccs_stor_og_eor) 'Links EOR to Total Oil/Gas Storage' /
    eor_on.oil_gas_on
    eor_off.oil_gas_off
/;

set map_ccs_stor_dist_cat(ccs_stor_dist_cat,ccs_stor) 'Maps Storage Types to Location Categories' /
    aquif.(aqui_on,aqui_off)
    oil_gas_on.(oil_gas_no_eor_on,eor_on)
    oil_gas_off.(oil_gas_no_eor_off,eor_off)
    coal_beds.ecbm
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_ccs'

parameter ccs_capture_eff(*);
$load ccs_capture_eff

parameter emi_capt(fuel);
$loaddc emi_capt

* Definition of floor costs for each country and technology
parameter ccs_floor_cost(*, n) 'Floor Investment Cost [T$/TW]';
$loaddc ccs_floor_cost

parameter ccs_stor_cap_aqui(n,*) 'Storage capacity for aquifers storage';
$loaddc ccs_stor_cap_aqui

parameter ccs_stor_cap_ecbm(n,*) 'Storage capacity for coal bed storage';
$loaddc ccs_stor_cap_ecbm

parameter ccs_stor_cap_og(n,*) 'Storage capacity for oil and gas fields storage';
$loaddc ccs_stor_cap_og

parameter ccs_stor_cap_eor(n) 'Storage capacity for eor storage';
$loaddc ccs_stor_cap_eor

parameter ccs_stor_share_onoff(n,*) 'Share of storage capacity ONshore and OFFshore';
$loaddc ccs_stor_share_onoff

parameter ccs_stor_dist(n,*) 'average distance in the country for different storage types in [km]';
$loaddc ccs_stor_dist

* LEARNING
parameter ccs_spill_factor(jlccs,jllccs) 'Matrix of share in learning contribution between ccs technologies';
$loaddc ccs_spill_factor

* Table of learning coefficient for each tech
parameter ccs_learn0(jlccs);
$loaddc ccs_learn0

parameter ccs_learn(jlccs,t);
ccs_learn(jlccs,t) = ccs_learn0(jlccs);

parameter ccs_wcum0(jlccs) 'minimum installed cumulated capacity after which learning starts [TW]';
$loaddc ccs_wcum0

parameter ccs_wcum_spill(jlccs,t) 'installed capacity at each time step considering spillover effect among technologies [TW]'
;

* STORAGE
parameter ccs_stor_dist_avg(n,ccs_stor) 'Avg distance from CCS power plants to storage sites [km] from Hendriks 2004';

loop((ccs_stor_dist_cat,ccs_stor)$(map_ccs_stor_dist_cat(ccs_stor_dist_cat,ccs_stor)),
    ccs_stor_dist_avg(n,ccs_stor) = ccs_stor_dist(n,ccs_stor_dist_cat)
);

parameter ccs_stor_cost_estim(ccs_stor,ccs_stor_estim) 'storage cost, [T$/GtonCO2]';
$loaddc ccs_stor_cost_estim
$gdxin

parameter ccs_stor_cost(ccs_stor,n) 'storage cost, [T$/GtonCO2]';
ccs_stor_cost(ccs_stor,n) = ccs_stor_cost_estim(ccs_stor,'%ccs_stor_cost%');

scalar ccs_transp_coeff 'coefficients of transport costs, considering that it is almost constant for large mass flow rates [$/(tonCO2*km)]' / 0.006667034 /
;

parameter ccs_stor_cap_og_onoff(n,ccs_stor_estim,ccs_stor_og_eor) 'storage capacity of oil and gas fields divided into ONshore and OFFshore GtCO2';
parameter ccs_stor_cap_max(n,ccs_stor_estim,ccs_stor)             'storage capacity of each storage type GtCO2';
parameter ccs_leak_rate(ccs_stor,t,n)                             '%/yr of cumulated stored CO2 leakages';


parameter ccs_max_inj_rate(t,n) 'Maximum annual CCS injection rate [GtCO2/yr]';

$gdxin '%datapath%data_mod_ccs_storage'
* (Gidden et al., submitted) geological storage capacity estimates
* Indices:
* Category: technical_potential, prudent_limit, oil_gas_basin
* Location: offshore, onshore, total
* n: region
parameter ccs_stor_max_gidden(*,*,n) 'CCS storage upper bound [GtC]';
$loaddc ccs_stor_max_gidden
$gdxin

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

* Storage capacity: total of aquifer dividing into ON and OFF
ccs_stor_cap_max(n,ccs_stor_estim,ccs_stor_aqui) = ccs_stor_cap_aqui(n,ccs_stor_estim) * ccs_stor_share_onoff(n,ccs_stor_aqui);

* Storage capacity: total of og, eor included
ccs_stor_cap_og_onoff(n,ccs_stor_estim,ccs_stor_og_eor) = ccs_stor_cap_og(n,ccs_stor_estim) * ccs_stor_share_onoff(n,ccs_stor_og_eor);

* Storage capacity: total of ecbm which is ON only
ccs_stor_cap_max(n,ccs_stor_estim,'ecbm') = ccs_stor_cap_ecbm(n,ccs_stor_estim);

* Storage capacity: total of eor dividing into ON and OFF
loop((ccs_stor_eor,ccs_stor_og_eor)$(map_ccs_stor_eor(ccs_stor_eor,ccs_stor_og_eor)),
     ccs_stor_cap_max(n,ccs_stor_estim,ccs_stor_eor) = ccs_stor_cap_eor(n)*ccs_stor_share_onoff(n,ccs_stor_og_eor)
);

* Storage capacity: total of og, eor excluded
loop((ccs_stor_og,ccs_stor_og_eor,ccs_stor_eor)$(map_ccs_stor_og(ccs_stor_og,ccs_stor_og_eor,ccs_stor_eor)),
   ccs_stor_cap_max(n,ccs_stor_estim,ccs_stor_og) = max(ccs_stor_cap_og_onoff(n,ccs_stor_estim,ccs_stor_og_eor)-ccs_stor_cap_max(n,ccs_stor_estim,ccs_stor_eor),1e-7)
);

* Emission factors fix
emi_capt('coal') = emi_st('coal');
emi_capt('gas') = emi_st('gas');

ccs_leak_rate(ccs_stor,t,n) = %leak_input%;

* Default maximum annual CCS Injection Rate
ccs_max_inj_rate(t,n) = 20 / c2co2; # 20 GtCO2/yr
ccs_max_inj_rate(t,n)$(year(t) le 2050 ) = 5 / c2co2; # 5 GtCO2/yr
* Region allocation according to storage estimates from Gidden et al. (2025)
ccs_max_inj_rate(t,n) = ccs_max_inj_rate(t,n) * ccs_stor_max_gidden('technical_potential','total',n) / 
                                                sum(nn,ccs_stor_max_gidden('technical_potential','total',nn));

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable MCOST_EMI(e,t,n) 'Average cost of emission-related entities [T$/GTonC]';
loadvarbnd(MCOST_EMI,'(e,t,n)',1e-5,0,+inf);

positive variable Q_CCS(sink,ccs_stor,t,n) 'Sequestrated CO2 for each storage type [GtonC/Yr]';
loadvarbnd(Q_CCS, '(sink, ccs_stor,t,n)',0,0,+inf);

positive variable CUM_Q_CCS(ccs_stor,t,n) 'Cumulative quantity of co2 that is stored for each storage type [GtonC]';
loadvarbnd(CUM_Q_CCS, '(ccs_stor,t,n)',0,0,+inf);

Q_EMI.up('co2_plant_ccs',t,n) = 0;
COST_EMI.fx('co2_plant_ccs',tfirst,n) = 0;
I_EN.up(jlccs,t,n)$(year(t) le 2010) = 0;# = I_EN.lo(jlccs,t,n);

Q_CCS.fx(sink,ccs_stor,tfirst,n) = 0;
CUM_Q_CCS.fx(ccs_stor,tfirst,n) = sum(sink, tlen(tfirst) * Q_CCS.lo(sink,ccs_stor,tfirst,n));
CUM_Q_CCS.up(ccs_stor,tnofirst(t),n) = max(ccs_stor_cap_max(n,'%ccs_stor_cap_max%',ccs_stor) / c2co2,1e-5);

* Maximum CCS until 2030 1GtCO2
Q_EMI.lo('co2_plant_ccs',t,n)$(year(t) le 2025) = - 0.5 / c2co2 * sum(ccs_stor,ccs_stor_cap_max(n,'%ccs_stor_cap_max%',ccs_stor)) / sum((ccs_stor,nn),ccs_stor_cap_max(nn,'%ccs_stor_cap_max%',ccs_stor));
Q_EMI.lo('co2_plant_ccs',t,n)$(year(t) eq 2030) = - 1 / c2co2 * sum(ccs_stor,ccs_stor_cap_max(n,'%ccs_stor_cap_max%',ccs_stor)) / sum((ccs_stor,nn),ccs_stor_cap_max(n,'%ccs_stor_cap_max%',ccs_stor));


Q_EMI.lo('ccs',t,n) = - ccs_max_inj_rate(t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_emi_ccs_%clt%
eqcost_emi_sinks_%clt%
eq_stor_ccs_cum_%clt%
eq_emi_stor_ccs_%clt%
eq_emi_leak_ccs_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

eqq_emi_ccs_%clt%(t,n)$(mapn_th('%clt%') and tnofirst(t))..
                Q_EMI('co2_plant_ccs',t,n) =e= - sum((fuel,jfed)$(jccs(jfed) and csi(fuel,jfed,t,n)),
                                     Q_IN(fuel,jfed,t,n) * emi_sys('co2_ffi',t,n) * emi_capt(fuel) * ccs_capture_eff(jfed))
;

eqcost_emi_sinks_%clt%(t,n)$(mapn_th('%clt%') and tnofirst(t))..
                COST_EMI('co2_plant_ccs',t,n) =e=
                         sum(ccs_stor, Q_CCS('co2_plant_ccs',ccs_stor,t,n) * ccs_transp_coeff * c2co2 * 1e-3 * ccs_stor_dist_avg(n,ccs_stor) +
                                       Q_CCS('co2_plant_ccs',ccs_stor,t,n) * ccs_stor_cost(ccs_stor,n) * c2co2)
;

eq_stor_ccs_cum_%clt%(ccs_stor,tp1,t,n)$(mapn_th1('%clt%') and tnofirst(t))..
                CUM_Q_CCS(ccs_stor,tp1,n) =e= CUM_Q_CCS(ccs_stor,t,n) * (1 - ccs_leak_rate(ccs_stor,t,n))**tlen(t) + sum(sink, tlen(t) * Q_CCS(sink,ccs_stor,t,n))
;

eq_emi_stor_ccs_%clt%(t,n)$(mapn_th('%clt%'))..
                Q_EMI('co2_plant_ccs',t,n) =e= - sum(ccs_stor, Q_CCS('co2_plant_ccs',ccs_stor,t,n))
;

eq_emi_leak_ccs_%clt%(t,n)$(mapn_th('%clt%'))..
                Q_EMI('co2_ccs_leak',t,n) =e= sum(ccs_stor, (1 - (1 - ccs_leak_rate(ccs_stor,t,n))**tlen(t)) * CUM_Q_CCS(ccs_stor,t,n)) / tlen(t);

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(MCOST_EMI,'(e,t,n)')
tfixvar(Q_CCS,'(sink,ccs_stor,t,n)')
tfixvar(CUM_Q_CCS,'(ccs_stor,t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

MCOST_EMI.fx('ccs',t,n) = div0(COST_EMI.l('ccs',t,n), Q_EMI.l('ccs',t,n));
MCOST_EMI.fx('co2_plant_ccs',t,n) = div0(COST_EMI.l('co2_plant_ccs',t,n), Q_EMI.l('co2_plant_ccs',t,n));

* World cumulative capital in CCS plant
wcum(jlccs,tfirst) = sum(n, K_EN.l(jlccs,tfirst,n));
loop((tnofirst(t),tm1)$pre(tm1,t),
    wcum(jlccs,t) = wcum(jlccs,tm1) + 
                    tlen(tm1) * sum(n, I_EN.l(jlccs,tm1,n) / MCOST_INV.l(jlccs,tm1,n));
);

ccs_wcum_spill(jlccs,t) = sum(jllccs, ccs_spill_factor(jlccs,jllccs) * wcum(jllccs,t));

MCOST_INV.fx(jlccs,t,n)$(ccs_wcum_spill(jlccs,t) gt ccs_wcum0(jlccs)) = max(ccs_floor_cost(jlccs,n), 
            mcost_inv0(jlccs,t,n) * (ccs_wcum_spill(jlccs,t) / ccs_wcum0(jlccs))**(-ccs_learn(jlccs,t)));

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
jccs
jlccs
sink

* Parameters
ccs_capture_eff
emi_capt
ccs_leak_rate
ccs_learn
ccs_stor_cap_max
ccs_stor_max_gidden
ccs_stor_cap_og_onoff
ccs_stor_cost
ccs_stor_dist_avg
ccs_wcum0
ccs_wcum_spill
ccs_max_inj_rate

* Variables
CUM_Q_CCS
MCOST_EMI
Q_CCS

$endif
