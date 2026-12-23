*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_wind.gms
* Wind energy module
* - onshore and offshore
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set j                      / elwind, elwindon, elwindoff /;
set jreal(j)               / elwindon, elwindoff /;
set jel(jreal)             / elwindon, elwindoff /;
set jinv(jreal)            / elwindon, elwindoff /;

set jel_own_mu(jel)        / elwindon, elwindoff /;
set jinv_own_k(jinv)       / elwindon, elwindoff /;

set jel_ren(jel)           / elwindon, elwindoff /;
set j_curt(j)              / elwindon, elwindoff /;
set jreal_to_scale(jreal)  / elwindon, elwindoff /;
set j_to_scale(j)          / elwind, elwindon, elwindoff /;
set jinv_to_scale(jinv)    / elwindon, elwindoff /;

set jel_wind(jel)          / elwindon, elwindoff /;
set jreal_wind(jreal)      / elwindon, elwindoff /;
set jinv_wind(jinv)        / elwindon, elwindoff /;

set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
        el.elwind
        elwind.(elwindon,elwindoff)
/;

set jmcost_inv(jreal)      / elwindon, elwindoff /;

set iq                     / ces_elwind/;
set ices_el(iq)            / ces_elwind/;

set map_ices_el(ices_el,j) / ces_elwind.elwind /;

set wind_dist              / near, inter, far /;
set wind_depth             / shallow, trans, deep /;
set wind_class             / c1*c9 /;
alias(wind_class,wind_class2);
set wind_type              / onshore, offshore /;

set jintren(j) / elwind /;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

scalar yearly_hours / 8760 /;

* overall renewables parameters
parameter floor_cost(jreal) 'Floor cost for non-constant cost technologies [$/W]';

$gdxin '%datapath%data_mod_wind'

parameter windon_pot0(n,wind_dist,wind_class) 'Onshore wind potential [TW]';
$loaddc windon_pot0=windon_pot

parameter windoff_pot0(n,wind_dist,wind_depth,wind_class) 'Offshore wind potential [TW]';
$loaddc windoff_pot0=windoff_pot

parameter cap_factor(wind_class) 'Wind capacity factors';
$loaddc cap_factor

$gdxin

parameter windon_pot(n,wind_dist,wind_class) 'Onshore wind potential [TW]';
parameter windoff_pot(n,wind_dist,wind_depth,wind_class) 'Offshore wind potential [TW]';

parameter k_en0_windon(wind_class,t,n) 'Onshore wind installed/baseline capacity (associated to the proper wind class) [TW]';
parameter k_en0_windoff(wind_class,t,n) 'Offshore wind installed/baseline capacity (associated to the proper wind class) [TW]';


$gdxin '%datapath%data_validation.gdx'
parameter mcost_inv_valid_windon(*,t,n);
parameter mcost_inv_valid_windoff(*,t,n);
$loaddc mcost_inv_valid_windon=mcost_inv_valid_irena_windon mcost_inv_valid_windoff=mcost_inv_valid_irena_windoff
parameter oem_valid_windon(*,t,n);
parameter oem_valid_windoff(*,t,n);
$loaddc oem_valid_windon=oem_valid_irena_windon oem_valid_windoff=oem_valid_irena_windoff
$gdxin

parameter windoff_costinv(wind_depth) 'Multiplier coefficient for investment cost between depth';
windoff_costinv('trans') = 1;
windoff_costinv('deep') = 1 + (1 / 13);
windoff_costinv('shallow') = 1 - (1 / 13);

* Floor costs
* The offshore wind floor cost is meant to be the near one: the intermediate and far ones always feature the fix transmission cost
floor_cost('elwindon') = 0.5;
floor_cost('elwindoff') = 0.9;

* learning rates (updated from IRENA Power Generation Costs in 2019 report, LCOE based)
* 10% for offshore wind, 23% for onshore wind, 23% for CSP and 36% for solar PV.
* Learning by doing coefficients, converted from learning rates
rd_coef('elwindon','lbd') = log2(1 - 0.23);
rd_coef('elwindoff','lbd') = log2(1 - 0.10);

scalar wind_spill_wcum 'Share of the on/offshore wcum contributing to off/onshore learning';
wind_spill_wcum = 0.8 ;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_dynamic_calibration_data'

* calibrated in calib_solar
execute_load '%tfpgdx%', k_en0_windon, k_en0_windoff, windon_pot, windoff_pot;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

parameter wind_mu(wind_class);
wind_mu(wind_class) = cap_factor(wind_class) * yearly_hours;

delta_en(jreal_wind,t,n)=delta_en0(jreal_wind,n);
delta_lcost(jreal_wind,t,n)=delta_en0(jreal_wind,n);

mcost_inv0('elwindon',tcalib,n) = mcost_inv_valid_windon('elwindon',tcalib,n);
mcost_inv0('elwindon',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0('elwindon',tt,n));

mcost_inv0('elwindoff',tcalib,n) = mcost_inv_valid_windoff('elwindoff',tcalib,n);
mcost_inv0('elwindoff',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0('elwindoff',tt,n));


oem('elwindon',t,n)$(year(t) le 2020) = oem_valid_windon('elwindon',t,n);
oem('elwindon',t,n)$(year(t) gt 2020) = valuein(2020,oem_valid_windon('elwindon',tt,n));
oem('elwindoff',t,n)$(year(t) le 2020) = oem_valid_windoff('elwindoff',t,n);
oem('elwindoff',t,n)$(year(t) gt 2020) = valuein(2020,oem_valid_windoff('elwindoff',tt,n));

k_en0('elwindon',t,n) = max(1e-8,sum(wind_class,k_en0_windon(wind_class,t,n)));
k_en0('elwindoff',t,n) = max(1e-8,sum(wind_class,k_en0_windoff(wind_class,t,n)));

* Default mu for wind plants
mu('elwindon',tcalib,n)$k_en0('elwindon',tcalib,n) = sum(wind_class, wind_mu(wind_class)) / card(wind_class);
mu('elwindoff',tcalib,n)$k_en0('elwindoff',tcalib,n) = sum(wind_class, wind_mu(wind_class)) / card(wind_class);

* Weighted mu for wind plants
mu('elwindon',tcalib,n)$k_en0('elwindon',tcalib,n) = sum(wind_class, wind_mu(wind_class) * k_en0_windon(wind_class,tcalib,n)) / k_en0('elwindon',tcalib,n);
mu('elwindoff',tcalib,n)$k_en0('elwindoff',tcalib,n) = sum(wind_class, wind_mu(wind_class) * k_en0_windoff(wind_class,tcalib,n)) / k_en0('elwindoff',tcalib,n);

mu('elwindon',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mu('elwindon',tt,n));
mu('elwindoff',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mu('elwindoff',tt,n));

* Short-term feasibility constraints for wind power deployment
* Regional onshore wind growth rate limit through 2040
mkt_growth_rate('elwindon',t,n)$(not tfix(t) and year(t) le 2040) = 0.15;
mkt_growth_rate('elwindon',t,n)$(not tfix(t) and year(t) le 2030) = 0.05;

* China-specific onshore wind growth rate through 2040 
mkt_growth_rate('elwindon',t,n)$(not tfix(t) and is_china(n) and year(t) le 2030) = 0.1;

* Global onshore wind capacity upper bound through 2030
**K_EN.up('elwindon',t,n)$(not tfix(t) and year(t) le 2030) = 2.0;

** India offshore wind growth rate in 2020
*mkt_growth_rate('elwindoff',t,'india')$(not tfix(t) and is_china(n) and year(t) eq 2020) = 0.25;
** Transition economies onshore wind growth rate in 2030
*mkt_growth_rate('elwindon',t,'te')$(not tfix(t) and is_china(n) and year(t) eq 2030) = 0.25;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable I_EN_WINDON(wind_dist,wind_class,t,n);
loadvarbnd(I_EN_WINDON,'(wind_dist,wind_class,t,n)',1e-8,1e-12,1);

variable I_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n);
loadvarbnd(I_EN_WINDOFF,'(wind_dist,wind_depth,wind_class,t,n)',1e-8,1e-12,1);

variable K_EN_WINDON(wind_dist,wind_class,t,n);
loadvarbnd(K_EN_WINDON,'(wind_dist,wind_class,t,n)',1e-6,1e-6,1e6);
K_EN_WINDON.fx('near',wind_class,t,n)$(year(t) le 2020) = max(1e-6, k_en0_windon(wind_class,t,n));
K_EN_WINDON.fx('near',wind_class,t,n)$(year(t) eq 2025) = max(1e-6, k_en0_windon(wind_class,t,n));
K_EN_WINDON.fx(wind_dist,wind_class,t,n)$((year(t) le 2025) and (not sameas(wind_dist, 'near'))) = 1e-6;
K_EN_WINDON.lo(wind_dist,wind_class,t,n)$(year(t) gt 2025) = valuein(2025, K_EN_WINDON.l(wind_dist,wind_class,tt,n));
K_EN_WINDON.up(wind_dist,wind_class,t,n)$(year(t) gt 2025) = max(K_EN_WINDON.lo(wind_dist,wind_class,t,n), windon_pot(n,wind_dist,wind_class));

variable K_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n);
loadvarbnd(K_EN_WINDOFF,'(wind_dist,wind_depth,wind_class,t,n)',1e-6,1e-6,1e6);
K_EN_WINDOFF.fx('near','shallow',wind_class,t,n)$(year(t) le 2020) = max(1e-6,k_en0_windoff(wind_class,t,n));
K_EN_WINDOFF.fx('near','shallow',wind_class,t,n)$(year(t) eq 2025) = max(1e-6,k_en0_windoff(wind_class,t,n));
K_EN_WINDOFF.fx(wind_dist,wind_depth,wind_class,t,n)$((year(t) le 2025) and (not ((sameas(wind_dist, 'near')) and (sameas(wind_depth, 'shallow'))))) = 1e-6;
K_EN_WINDOFF.lo(wind_dist,wind_depth,wind_class,t,n)$(year(t) gt 2025) = valuein(2025, K_EN_WINDOFF.l(wind_dist,wind_depth,wind_class,tt,n));
K_EN_WINDOFF.up(wind_dist,wind_depth,wind_class,t,n)$(year(t) gt 2025) = max(K_EN_WINDOFF.lo(wind_dist,wind_depth,wind_class,t,n), windoff_pot(n,wind_dist,wind_depth,wind_class));

K_EN.lo(jel_wind,t,n)$((K_EN.lo(jel_wind,t,n) lt K_EN.up(jel_wind,t,n)) and year(t) ge 2025) = valuein(2025, k_en_valid_tot(jel_wind,t,n));

variable Q_EN_WINDON(wind_dist,wind_class,t,n);
loadvarbnd(Q_EN_WINDON,'(wind_dist,wind_class,t,n)',1e-8,1e-8,1e8);
Q_EN_WINDON.up(wind_dist,wind_class,t,n) = max(1e-8,windon_pot(n,wind_dist,wind_class) * wind_mu(wind_class));

variable Q_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n);
loadvarbnd(Q_EN_WINDOFF,'(wind_dist,wind_depth,wind_class,t,n)',1e-8,1e-8,1e8);
Q_EN_WINDOFF.up(wind_dist,wind_depth,wind_class,t,n) = max(1e-8,windoff_pot(n,wind_dist,wind_depth,wind_class) * wind_mu(wind_class));

positive variable MCOST_INV_WINDOFF(wind_depth,t,n);
loadvar(MCOST_INV_WINDOFF,'(wind_depth,t,n)',1e-8);

* Link core variables upper bounds to module specific upper bounds
Q_EN.up('elwindon',t,n) = Q_EN_BC.up('elwindon',t,n);
Q_EN.up('elwindoff',t,n) = Q_EN_BC.up('elwindoff',t,n);
K_EN.up('elwindon',t,n) = min(K_EN.up('elwindon',t,n),sum((wind_dist,wind_class),K_EN_WINDON.up(wind_dist,wind_class,t,n)));
K_EN.up('elwindoff',t,n) = min(K_EN.up('elwindoff',t,n),sum((wind_dist,wind_depth,wind_class),K_EN_WINDOFF.up(wind_dist,wind_depth,wind_class,t,n)));
I_EN.up('elwindon',t,n) = sum((wind_dist,wind_class),I_EN_WINDON.up(wind_dist,wind_class,t,n));
I_EN.up('elwindoff',t,n) = sum((wind_dist,wind_depth,wind_class),I_EN_WINDOFF.up(wind_dist,wind_depth,wind_class,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_en_mu_windon_%clt%
eqq_en_mu_windoff_%clt%
eqk_en_windon_%clt%
eqk_en_windoff_%clt%
eqq_en_windon_sum_%clt%
eqq_en_windoff_sum_%clt%
eqk_en_windon_sum_%clt%
eqk_en_windoff_sum_%clt%
eqi_en_windon_sum_%clt%
eqi_en_windoff_sum_%clt%
eqk_en_windoffon_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Capacity limits in the wind onshore electrical sector
eqq_en_mu_windon_%clt%(wind_dist,wind_class,t,n)$(mapn_th('%clt%') and windon_pot(n,wind_dist,wind_class))..
    Q_EN_WINDON(wind_dist,wind_class,t,n) =l= wind_mu(wind_class) * K_EN_WINDON(wind_dist,wind_class,t,n);

* Capacity limits in the wind offshore electrical sector
eqq_en_mu_windoff_%clt%(wind_dist,wind_depth,wind_class,t,n)$(mapn_th('%clt%') and windoff_pot(n,wind_dist,wind_depth,wind_class))..
    Q_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n) =l= wind_mu(wind_class) * K_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n);

* Wind onshore electrical generation plants (new)
eqk_en_windon_%clt%(wind_dist,wind_class,t,tp1,n)$(mapn_th1('%clt%') and windon_pot(n,wind_dist,wind_class))..
    K_EN_WINDON(wind_dist,wind_class,tp1,n) =e= K_EN_WINDON(wind_dist,wind_class,t,n) * (1 - delta_en('elwindon',t,n))**tlen(t) +
                                                tlen(t) * I_EN_WINDON(wind_dist,wind_class,t,n) / MCOST_INV('elwindon',t,n);

* Wind offshore electrical generation plants (new)
eqk_en_windoff_%clt%(wind_dist,wind_depth,wind_class,t,tp1,n)$(mapn_th1('%clt%') and windoff_pot(n,wind_dist,wind_depth,wind_class))..
    K_EN_WINDOFF(wind_dist,wind_depth,wind_class,tp1,n) =e= K_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n) * (1 - delta_en('elwindoff',t,n))**tlen(t) +
                                                            tlen(t) * I_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n) / MCOST_INV_WINDOFF(wind_depth,t,n);

* Total onshore wind energy production
eqq_en_windon_sum_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN_BC('elwindon',t,n) =e= sum((wind_dist,wind_class), Q_EN_WINDON(wind_dist,wind_class,t,n));

* Total offshore wind energy production
eqq_en_windoff_sum_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN_BC('elwindoff',t,n) =e= sum((wind_dist,wind_depth,wind_class), Q_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n));

* Total onshore wind capacity
eqk_en_windon_sum_%clt%(t,n)$(mapn_th('%clt%') and not tcalib(t))..
    K_EN('elwindon',t,n) =e= sum((wind_dist,wind_class), K_EN_WINDON(wind_dist,wind_class,t,n));

* Total offshore wind capacity
eqk_en_windoff_sum_%clt%(t,n)$(mapn_th('%clt%') and not tcalib(t))..
    K_EN('elwindoff',t,n) =e= sum((wind_dist,wind_depth,wind_class), K_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n));

* Total onshore wind investment
eqi_en_windon_sum_%clt%(t,tp1,n)$(mapn_th1_last('%clt%'))..
    I_EN('elwindon',t,n) =e= sum((wind_dist,wind_class), I_EN_WINDON(wind_dist,wind_class,t,n));

* Total offshore wind investment
eqi_en_windoff_sum_%clt%(t,tp1,n)$(mapn_th1_last('%clt%'))..
    I_EN('elwindoff',t,n) =e= sum((wind_dist,wind_depth,wind_class), I_EN_WINDOFF(wind_dist,wind_depth,wind_class,t,n));

* Ensure that offshore wind capacity is at least 1% of onshore wind capacity
eqk_en_windoffon_%clt%(t,n)$(mapn_th('%clt%') and year(t) gt 2025 and year(t) le 2100)..
    K_EN('elwindoff',t,n) =g= 0.01 * K_EN('elwindon',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfix1var(I_EN_WINDON,'(wind_dist,wind_class,t,n)')
tfix1var(I_EN_WINDOFF,'(wind_dist,wind_depth,wind_class,t,n)')
tfixvar(K_EN_WINDON,'(wind_dist,wind_class,t,n)')
tfixvar(K_EN_WINDOFF,'(wind_dist,wind_depth,wind_class,t,n)')
tfixvar(Q_EN_WINDON,'(wind_dist,wind_class,t,n)')
tfixvar(Q_EN_WINDOFF,'(wind_dist,wind_depth,wind_class,t,n)')
tfixvar(MCOST_INV_WINDOFF,'(wind_depth,t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='before_nashloop'

wcum(jreal_wind,tfirst) = sum(n,K_EN.l(jreal_wind,tfirst,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

loop((tnofirst(t),tm1)$pre(tm1,t),
wcum(jinv_wind,t) = wcum(jinv_wind,tm1) + tlen(t) * sum(n, I_EN.l(jinv_wind,tm1,n) / MCOST_INV.l(jinv_wind,tm1,n));
);

MCOST_INV.fx('elwindon',t,n)$(not tfix(t) and year(t) le 2020) = mcost_inv_valid_windon('elwindon',t,n);

MCOST_INV_WINDOFF.fx(wind_depth,t,n)$(not tfix(t) and year(t) le 2020) = mcost_inv_valid_windoff('elwindoff',t,n) * windoff_costinv(wind_depth);

MCOST_INV.fx('elwindon',t,n)$(not tfix(t) and year(t) gt 2020) = max(floor_cost('elwindon'),
                                           valuein(2020,MCOST_INV.lo('elwindon',tt,n)) *
                                           ((wcum('elwindon',t) + wind_spill_wcum * (wcum('elwindoff',t))) /
                                            (valuein(2020,wcum('elwindon',tt)) + wind_spill_wcum * (valuein(2020,wcum('elwindoff',tt)))))**rd_coef('elwindon','lbd'));
MCOST_INV_WINDOFF.fx(wind_depth,t,n)$(not tfix(t) and year(t) gt 2020) = max(floor_cost('elwindoff'),
                                           valuein(2020,MCOST_INV_WINDOFF.lo(wind_depth,tt,n)) *
                                           ((wcum('elwindoff',t) + wind_spill_wcum*(wcum('elwindon',t))) /
                                            (valuein(2020,wcum('elwindoff',tt)) + wind_spill_wcum * (valuein(2020,wcum('elwindon',tt)))))**rd_coef('elwindoff','lbd'));

MCOST_INV.fx('elwindoff',t,n)$((not tfix(t)) and (K_EN.l('elwindoff',t,n) ne 0)) = sum(wind_depth,MCOST_INV_WINDOFF.lo(wind_depth,t,n) * 
                                                                                                  sum((wind_dist,wind_class), K_EN_WINDOFF.l(wind_dist,wind_depth,wind_class,t,n))) / 
                                                                                    K_EN.l('elwindoff',t,n);
MCOST_INV.fx('elwindoff',t,n)$((not tfix(t)) and (K_EN.l('elwindoff',t,n) eq 0)) = smin(wind_depth,MCOST_INV_WINDOFF.lo(wind_depth,t,n));
MCOST_INV.fx('elwindoff',t,n)$(not tfix(t) and year(t) le 2020) = mcost_inv_valid_windoff('elwindoff',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
jel_wind
jinv_wind
jreal_wind
wind_class
wind_depth
wind_dist
wind_type

* Parameters
k_en0_windon
wind_mu
cap_factor
wind_spill_wcum
yearly_hours
windoff_pot
windon_pot

* Variables
I_EN_WINDOFF
I_EN_WINDON
K_EN_WINDOFF
K_EN_WINDON
MCOST_INV_WINDOFF
Q_EN_WINDOFF
Q_EN_WINDON

$endif

