*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/core_emissions.gms
* Carbon Emissions Module
*
* This module handles all emissions-related calculations including:
* - CO2 emissions accounting and tracking
*   - Total CO2 emissions across all sectors
*   - CO2 from fossil fuels and industry (FFI)
*   - CO2 capture and storage (CCS)
* - Carbon pricing and emission costs
*   - Carbon taxes and permit prices
*   - Sectoral emission costs
* - Emissions trading and permit markets
*   - Regional and global permit trading
*   - Market clearing conditions
* - Other greenhouse gas (GHG) emissions
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'
* Sets for emissions accounting and tracking
set e 'Emissions-related entities' /
    co2         'Total CO2 emissions'
    co2_ffi     'CO2 from fossil fuels and industry' 
    co2_ffi_ccs 'CO2 captured and stored from fossil fuels and industry'
    nip         'Net import of emission permits'
    kghg        'Kyoto greenhouse gases'
/;
alias(e,ee);

* Mapping between emission categories
set map_e(e,ee) 'Relationships between emission categories' /
    co2.co2_ffi
/;

* Greenhouse gas categories
set ghg(e) 'Greenhouse gases covered by the model' /
    co2
/;

* Emissions subject to carbon pricing
set e_tax(e) 'Emissions subject to carbon tax or subsidy' /
    co2_ffi
/;

* Emissions subject to quantity restrictions
set e_cap(e) 'Emissions subject to caps or quotas';

* Emissions that incur economic costs
set cce(e) 'Emissions with associated costs' /
    co2 'CO2 emissions costs'
/;

* Emissions with abatement options
set emac(e) 'Emissions with marginal abatement cost curves' / /;

* Emission inventory categories for adjustments
set sys 'Emission inventory categories requiring adjustments' /
    co2_ffi   'CO2 from fossil fuels and industry'
    co2_elheat 'CO2 from electricity and heat production'
/;

set c_mkt(e) 'Emission permit trading markets' /
    nip 'Net import/export of emission permits'
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Load stoichiometric coefficients for fuel emissions
$gdxin '%datapath%data_core_emissions'
parameter emi_st(fuel) 'Stoichiometric coefficients for converting fuel use to carbon emissions [GTonC/TWh]';
$loaddc emi_st
$gdxin

* System-specific emission adjustment factors
parameter emi_sys(sys,t,n) 'Adjustment factors for historical emissions by sector';
emi_sys(sys,t,n) = 1; # Initialize to 1 before calibration

* Load historical emissions validation data from CEDS database
$gdxin %datapath%data_validation
parameter q_emi_valid(*,t,n) 'Historical emissions data for validation [GtC/yr]';
$loaddc q_emi_valid=q_emi_valid_ceds
$gdxin

* Conversion factor from carbon to CO2 (molecular weight ratio)
scalar c2co2 'Conversion factor from carbon to CO2 (44/12)';
c2co2 = 44 / 12;

* Emissions permits cap by time period and region
parameter emi_cap(t,n) 'Emissions permits cap [GtC]';

* Shadow prices from emissions constraints
parameter m_eqq_emi_lim(t,n) 'Marginal value of emissions cap constraint [T$/GtC]';
parameter m_eqq_emi_tree(t,n,e) 'Marginal value of emissions accounting constraints [T$/GtC]';

* Carbon price trajectory 
parameter carbonprice(t,n) 'Carbon price (tax, permit price, or n.a.) [T$/GtC]';
carbonprice(t,n) = 0; # Initialize to zero

*-------------------------------------------------------------------------------
$elseif %phase%=='include_dynamic_calibration_data'

* Load emission system adjustment factors from dynamic calibration
execute_load '%tfpgdx%', emi_sys;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

* Main emissions variables
variable Q_EMI(e,t,n) 'Emissions-related quantities [GtCe/year]';
loadvarbnd(Q_EMI,'(e,t,n)',1,-inf,+inf);

* Set bounds for CO2 emissions
* Allow negative emissions up to -20 GtC/year for CO2 and fossil fuel CO2
Q_EMI.lo('co2',t,n) = -20;
Q_EMI.lo('co2_ffi',t,n) = -20;
* Cap fossil fuel CO2 emissions at 100 GtC/year
Q_EMI.up('co2_ffi',t,n) = 100;

* Set bounds for emissions trading
* Allow trading up to +/- 15 GtC/year in permit markets
Q_EMI.lo(c_mkt,t,n) = -15;
Q_EMI.up(c_mkt,t,n) = 15;

* Emissions costs 
variable COST_EMI(e,t,n) 'Emissions-related costs [T$/year]';
loadvarbnd(COST_EMI,'(cce,t,n)',0,-inf,+inf);

* Business-as-usual emissions data
variable BAU_Q_EMI(e,t,n) 'Baseline emissions [GtCe/year]';
execute_load '%baugdx%', BAU_Q_EMI=Q_EMI;

* Carbon permit prices
positive variable CPRICE(c_mkt,t) 'Carbon price of permits [T$/GtCeq]';
loadvarbnd(CPRICE,'(c_mkt,t)',0,0,+inf);

* Emissions abatement
variable Q_EMI_ABAT(e,t,n) 'GHG emission abatement [GtCe/year]';
loadvarbnd(Q_EMI_ABAT,'(emac,t,n)',1e-3,0,15);
* No abatement before 2015
Q_EMI_ABAT.fx(emac,t,n)$(year(t) le 2015) = 0;
* Only allow abatement for emissions with MAC curves
Q_EMI_ABAT.fx(e,t,n)$(not emac(e)) = 0;

* Biomass emissions parameter
parameter emi_bio_harv(t) 'Emissions from harvest and collection of biomass [GtC/TWh]';

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_emi_lim_%clt%
eqq_emi_tree_%clt%
eqq_emi_co2_ffi_%clt%

eqcost_emi_co2_%clt%

eq_mkt_clearing_nip_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* GHG emission cap
eqq_emi_lim_%clt%(t,n)$(mapn_th('%clt%') and t_cap(t,n))..
    sum(e_cap(e), Q_EMI(e,t,n)) =l= emi_cap(t,n) +
                                 sum(c_mkt$trading_t(c_mkt,t,n), Q_EMI(c_mkt,t,n));

* Compute total and sectoral emissions
eqq_emi_tree_%clt%(t,n,e)$(mapn_th('%clt%') and (sum(ee$map_e(e,ee),1)))..
    Q_EMI(e,t,n) =e= sum(ee$map_e(e,ee),Q_EMI(ee,t,n));

* Industrial CO2 emissions
eqq_emi_co2_ffi_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_ffi',t,n) =e= # Fossil fuel emissions
                            sum(f$emi_st(f), emi_st(f) * emi_sys('co2_ffi',t,n) * Q_FUEL(f,t,n)) +
                            # Emissions from biomass
                            sum(jfed$csi('solidbio',jfed,t,n), emi_bio_harv(t) * emi_capt('solidbio') * emi_sys('co2_ffi',t,n) * Q_IN('solidbio',jfed,t,n)) +
                            # Emissions from fuel extraction
                            sum(extract(f), Q_EMI_OUT(f,t,n)) +
                            # Captured emissions in the energy/industry sector
                            Q_EMI('co2_ffi_ccs',t,n);

* CO2 emission costs
eqcost_emi_co2_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_EMI('co2',t,n) =e= sum(c_mkt$trading_t(c_mkt,t,n), CPRICE.l(c_mkt,t)*Q_EMI(c_mkt,t,n));

* Emission permit market clearing for internal market
eq_mkt_clearing_nip_%clt%(c_mkt,t,'%clt%')$(internal(c_mkt))..
    sum(n$(mapn('%clt%') and trading_t(c_mkt,t,n)), Q_EMI(c_mkt,t,n)) =e= 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='before_nashloop'

Q_EMI.up(c_mkt,t,n)$((not tfix(t)) and (trading_t(c_mkt,t,n))) = 15;
Q_EMI.lo(c_mkt,t,n)$((not tfix(t)) and (trading_t(c_mkt,t,n))) = -15;
Q_EMI.fx(c_mkt,t,n)$((not tfix(t)) and (not trading_t(c_mkt,t,n))) = 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

loop(c_mkt,
carbonprice(t,n)$trading_t(c_mkt,t,n) = CPRICE.l(c_mkt,t);
);
carbonprice(t,n)$(ctax('co2_ffi',t,n)) = ctax('co2_ffi',t,n);

* Accounting for electrification in the transport sector
* Reference for default carbon efficiency rate: Fajardy and Daggash (2017)
emi_bio_harv(t) = 0.25 * (1 - 
                   sum((n,ices_el), QEL_OUT.l('edv_new',ices_el,t,n) + QEL_OUT.l('edv_old',ices_el,t,n) + 
                                    QEL_OUT.l('edv_stfr_new',ices_el,t,n) + QEL_OUT.l('edv_stfr_old',ices_el,t,n)) /
                   (sum((f,n,jfed)$(csi(f,jfed,t,n) and (jveh(jfed) or jfrt(jfed))),
                        Q_IN.l(f,jfed,t,n)) + 
                        sum((n,ices_el), QEL_OUT.l('edv_new',ices_el,t,n) + QEL_OUT.l('edv_old',ices_el,t,n) + 
                                    QEL_OUT.l('edv_stfr_new',ices_el,t,n) + QEL_OUT.l('edv_stfr_old',ices_el,t,n))
                    ))**2;

*-------------------------------------------------------------------------------
$elseif %phase%=='dynamic_calibration'

* Calibration of CO2 FFI for supply
emi_sys('co2_ffi',t,n)$(year(t) le 2020) = (q_emi_valid('co2_ffi',t,n) -
                                  sum(extract(f), Q_EMI_OUT.l(f,t,n)) -
                                  Q_EMI.l('co2_ffi_ccs',t,n)
                                 ) /
                                 (sum(fuel, emi_st(fuel) * Q_FUEL.l(fuel,t,n)) + 
                                  sum(jfed$csi('solidbio',jfed,t,n), emi_bio_harv(t) * 
                                                            emi_capt('solidbio') * 
                                    Q_IN.l('solidbio',jfed,t,n)));
emi_sys('co2_ffi',t,n)$(year(t) gt 2020) = valuein(2020, emi_sys('co2_ffi',tt,n));

emi_sys('co2_elheat',t,n)$(year(t) le 2020) = q_emi_valid('co2_elheat',t,n) /
                                 sum((fuel,jfed)$(jel(jfed) and csi(fuel,jfed,t,n)), 
                                     Q_IN.l(fuel,jfed,t,n) * (emi_st(fuel) - (emi_capt(fuel) * ccs_capture_eff(jfed))$jccs(jfed))
                                 );
emi_sys('co2_elheat',t,n)$(year(t) gt 2020) = valuein(2020, emi_sys('co2_elheat',tt,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(COST_EMI,'(e,t,n)')
tfixvar(Q_EMI,'(e,t,n)')
tfixvar(CPRICE,'(c_mkt,t)')

tfixpar(carbonprice,'(t,n)')   
tfixpar(m_eqq_emi_lim,'(t,n)') 
tfixpar(m_eqq_emi_tree,'(t,n,e)') 
tfixpar(emi_sys,'(sys,t,n)') 

*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'

emi_sys

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
cce
e
e_tax
e_cap
ghg
c_mkt
map_e

* Parameters
c2co2
carbonprice
emi_bio_harv
emi_cap
emi_st
emi_sys

* Variables
BAU_Q_EMI
COST_EMI
CPRICE
Q_EMI

* Summary parameters
m_eqq_emi_lim
m_eqq_emi_tree

$endif
