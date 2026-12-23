*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_ew.gms
* Enhanced Weathering (EW) Module
*
* This module implements enhanced weathering as a CDR technology.
* Enhanced weathering accelerates natural rock weathering by spreading finely
* ground silicate rocks (like basalt) on agricultural land, which then absorb
* CO2 from the air.
*
* Main references:
*
* Strefler et al. (2018) "Potential and costs of CDR by enhanced weathering of
* rocks"
* Environmental Research Letters, 13(3), 034010
* DOI: 10.1088/1748-9326/aaa9c4
*
* Beerling et al. (2020) "Potential for large-scale CO2 removal via enhanced
* rock weathering with croplands"
* Nature, 583, 242-248
* DOI: 10.1038/s41586-020-2448-9
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* $setglobal cdr_ew

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

* EW is a sector outside the production function tree
set el_out / ew /;

* In alternative, only renewables could be taken
set ices_ew(ices_el) /
    ces_elpc
    ces_elpb
    ces_elgas
    ces_elnuclearback
    ces_elwind
    ces_elpv
    ces_elcsp
/;

* Add enhanced weathering to the emission set
set e / co2_ew /;
set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    co2.co2_ew
/;

set e_tax(e) 'Subsidized emissions' /
    co2_ew
/;
set cce(e) 'Emissions-related entities that cost' /
    co2_ew
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Load available land data
parameter ew_avail_land(n) 'Available land for EW [km^2]';

$gdxin '%datapath%data_mod_ew.gdx'
$loaddc ew_avail_land
$gdxin

* The amount of land actually used can be limited because of physical or 
* policy/acceptability reasons 
parameter ew_avail_land_frac(n) 'Fraction of available land for EW that is used';
ew_avail_land_frac(n) = 1;

parameter ew_used_land(n) 'Land actually used for EW [km^2]';

scalar ew_co2_seq_potential 'Sequestration potential of EW for basalt [t CO2/t material]';
ew_co2_seq_potential = 0.3;
* Convert from CO2 to C to match units of Q_EMI
scalar ew_c_seq_potential;
ew_c_seq_potential = ew_co2_seq_potential / c2co2;

scalar ew_grain_size 'Grain size [10^-6 m]';
ew_grain_size = 20; # see Strefler fig. E-1
scalar ew_ssa 'Grain specific surface area [m^2/g]';
ew_ssa = 69.18 * ew_grain_size**(-1.24);
* This ew_ssa should be only for dunite, but it is the only one reported in Strefler...
scalar wr_grain 'Weathering rate at T=298 K [mol/(m^2 s)]';
wr_grain = 10**(-10.53);
scalar mmol_basalt 'Molar mass of basalt [g/mol]';
mmol_basalt = 125;
scalar wr_tref 'Weathering rate at T=298 K [1/yr]';
wr_tref = ew_ssa * wr_grain * mmol_basalt * 24 * 3600 * 365; # Eq. 2 Strefler

parameter ew_temp_factor(t,n) 'Temperature factor for EW rate';
scalar act_energy 'Activation energy for Arrhenius equation [J/mol]';
act_energy = 47500;
scalar r_gas 'Ideal gas constant [J/(mol K)]';
r_gas = 8.314472;

parameter weath_rate(t,n) 'Weathering rate [1/yr]';

scalar ew_en_demand 'Electricity demand for grinding [TWh/Gt]';
ew_en_demand = 6.62 * ew_grain_size**(-1.162) / twh2ej;

scalar ew_transp_dist 'Estimated distance between extraction site and crop [km]';
ew_transp_dist = 300;

scalar ew_transp_cost 'Cost for transport between extraction site and crop [T$/(km Gt)]';
ew_transp_cost = 0.05 * 1e-3;

parameter emi_frt_pv(jfrt,t,n) 'Yearly emissions per million vehicles [GtC/yr]';
parameter ave_emi_frt_pv(t,n) 'Yearly emissions per million vehicles averaged over vehicle types [GtC/yr]';

* Specific cost:
* investment + O&M for mining and rock grinding: 5.0 $/t rock + 25.1 $/t rock
* O&M + fuel for spreading: 12 $/t rock + 14 $/t rock
* Not including transport from extraction site to field and fuel for application on field
scalar ew_cost 'Specific cost [T$/Gt]';
ew_cost = 0.0561 + ew_transp_dist*ew_transp_cost;

* Maximum stock: 15 kg/m^2. Assumed to be maximum available mass on land at any time
scalar ew_max_per_area 'Maximum deployment [Gt/km^2]';
ew_max_per_area = 15 * 1e-6;

* Maximum yearly application: 40 t/(ha*yr) (taken as baseline in Beerling, methods section)
scalar ew_max_yearly_per_area 'Maximum yearly deposition rate [Gt/km^2]';
ew_max_yearly_per_area = 4 * 1e-6;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

* The planner can choose whether to do EW in warm or temperate climate
positive variables 
    EW_DEPOS(t,n) 'Ground rock annual deposition rate [Gt/yr]'
    EW_AVAIL(t,n) 'Rock mass on field, available for weathering [Gt]'     
    EW_WEATH(t,n) 'Average amount of rock weathered per year [Gt/yr]'
;

loadvarbnd(EW_DEPOS,'(t,n)',1e-5,0,500);
loadvarbnd(EW_AVAIL,'(t,n)',1e-5,0,2000);
loadvarbnd(EW_WEATH,'(t,n)',1e-5,0,500);

$if not set cdr_ew EW_DEPOS.up(t,n) = 0;

* Fix historical values to zero
EW_DEPOS.fx(t,n)$(year(t) le 2020) = 0;
EW_AVAIL.fx(t,n)$(year(t) le 2020) = 0;
EW_WEATH.fx(t,n)$(year(t) le 2020) = 0;

* Account for emissions from EW
Q_EMI.up('co2_ew',t,n) = 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqew_weath_%clt%
eqew_mass_balance_%clt%
eq_emi_ew_%clt%
eqq_el_ew_%clt%
eqcost_ew_%clt%
eq_max_ew_%clt%
eq_max_yearly_ew_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Enhanced weathering rate calculation:
* Computes the average weathering rate [Gt/yr] as sum of:
* 1. Weathering of existing rock mass on field (follows exponential decay)
* 2. Weathering of newly deposited rock (accounting for gradual deposition over time period)
eqew_weath_%clt%(t,n)$(mapn_th('%clt%'))..
    EW_WEATH(t,n) =e= (
        ## weathering of the material already on field at time t
        (1 - exp(-weath_rate(t,n)*tlen(t))) * EW_AVAIL(t,n)
        ## weathering of the material deposed between t and t+1
        + EW_DEPOS(t,n) * tlen(t) * (1 - 
            (1 - exp(-weath_rate(t,n)*tlen(t))) / (weath_rate(t,n)*tlen(t)))
    ) / tlen(t);

* Mass balance equation for enhanced weathering
eqew_mass_balance_%clt%(t,tp1,n)$(mapn_th1_last('%clt%'))..
    EW_AVAIL(tp1,n) =e= EW_AVAIL(t,n) 
                                  + tlen(t) * (EW_DEPOS(t,n) 
                                  - EW_WEATH(t,n));

* Compute net CO2 emissions from enhanced weathering (negative = sequestration)
eq_emi_ew_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_ew',t,n) =e= 
        # CO2 sequestered through enhanced weathering
        - ew_c_seq_potential * EW_WEATH(t,n)
        # CO2 emissions from transportation
        + (1e3 * EW_DEPOS(t,n) * ew_transp_dist) 
          / (km_demand_pv_stfr(t,n) * load_factor_stfr(t,n))  # Number of vehicles needed (millions) 
          * ave_emi_frt_pv(t,n);                              # Average emissions per vehicle

* Compute electricity demand for enhanced weathering operations
eqq_el_ew_%clt%(t,n)$(mapn_th('%clt%'))..
    EW_DEPOS(t,n) * ew_en_demand =e= 
        sum(ices_ew(ices_el), QEL_OUT('ew',ices_el,t,n));

* Total cost of enhanced weathering operations
eqcost_ew_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_EMI('co2_ew',t,n) =e= EW_DEPOS(t,n) * ew_cost;

* Maximum deployment constraint
eq_max_ew_%clt%(t,n)$(mapn_th('%clt%'))..
    EW_AVAIL(t,n) =l= ew_used_land(n) * ew_max_per_area;

* Maximum yearly deposition constraint
eq_max_yearly_ew_%clt%(t,n)$(mapn_th('%clt%'))..
    EW_DEPOS(t,n) =l= ew_used_land(n) * ew_max_yearly_per_area;

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* Correct the weathering rate from its standard value at 298 K
ew_temp_factor(t,n) = exp(act_energy/r_gas * (1/298 - 1/(273 + TEMP_REGION.l(t,n))));

weath_rate(t,n) = wr_tref * ew_temp_factor(t,n);

* Compute the average emission intensity for transportation based on vehicle fleet
* For simplicity, emissions from electric vehicles are neglected
emi_frt_pv(jfrt,t,n) = 0;
emi_frt_pv(jfrt,t,n)$(sameas(jfrt,'trad_stfr_old') or sameas(jfrt, 'trad_stfr_new')) = emi_st('oil') * emi_sys('co2_ffi',t,n) * fuel_cons_stfr(jfrt,t,n);

ave_emi_frt_pv(t,n) = sum(jfrt, emi_frt_pv(jfrt,t,n) * K_EN.L(jfrt,t,n)) / sum(jfrt, K_EN.l(jfrt,t,n));

ew_used_land(n) = ew_avail_land(n) * ew_avail_land_frac(n);

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(EW_DEPOS,'(t,n)')
tfixvar(EW_AVAIL,'(t,n)')
tfixvar(EW_WEATH,'(t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
ices_ew

* Parameters
ew_avail_land
ew_used_land
weath_rate

* Variables
EW_DEPOS
EW_AVAIL
EW_WEATH

$endif
