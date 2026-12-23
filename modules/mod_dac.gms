*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_dac.gms
* Direct Air Capture
* Select the DAC technology with the %dac_tech% parameter
* DAC technologies are based on Sievert et al. (2024)
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

* DAC technologies
* dac_{ls,ss,cao} are based on Sievert et al. (2024)
set j 'Technologies' /
dac_ls   'DAC with liquid sorbent'
dac_ss   'DAC with solid sorbent'
dac_cao  'DAC with calcium oxide'
/;

set jreal(j) 'Real Energy Technologies' /
dac_ls
dac_ss
dac_cao
/;

set jinv(jreal) 'Investable technologies' /
dac_ls
dac_ss
dac_cao
/;

set jmcost_inv(jreal) 'Technologies with non fixed m.cost of investments'/
dac_ls
dac_ss
dac_cao
/;

set jdac(jinv) 'DAC Technologies' /
dac_ls
dac_ss
dac_cao
/;

set e 'Emissions sources'       / 
co2_dac          # CO2 captured by DAC
co2_daccs        # CO2 captured by DAC and Sequestrated
co2_dac_heat     # CO2 from DAC's heating (not accounted in co2_dac)
co2_dac_heat_ccs # CO2 captured and sequestrated from DAC's heating
co2_dac_heat_ccu # CO2 captured and used from DAC's heating
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
co2.co2_daccs
ccs.co2_daccs
ccs.co2_dac_heat_ccs
co2_dac.co2_daccs
co2_ffi_ccs.co2_dac_heat_ccs
co2_dac_heat.co2_dac_heat_ccs
co2_dac_heat.co2_dac_heat_ccu
/;

set sink(e)  / 
co2_daccs
/;

set e_tax(e) 'Taxed emissions (subsidized for DACCS)' /
co2_daccs
/;

set jneldac(j) 'Nel energy sector providing heat to DAC' /
nelgas
/;

set ices_dac(ices_el) 'ele energy nodes to provide electricity to DAC' /
ces_elpc
ces_elpb
ces_elgas
ces_elnuclearback
ces_elwind
ces_elpv
ces_elcsp
/;

set cce(e) 'Emissions-related entities that cost' /
co2_daccs
/;

set el_out 'Electricity demand to withdraw from the production tree [TWh]'/
dac_ls
dac_ss
dac_cao 
/;

set dacel_out(el_out) 'DAC technologies using electricity' /
dac_ls
dac_ss
dac_cao
/;

set nel_out 'Non electricity demand to withdraw from the production tree [TWh]'/
dac_ls
dac_ss
dac_cao
/;

set dacnel_out(nel_out)  'DAC technologies using non-electric energy' /
dac_ls
dac_ss
dac_cao
/;

set dacel_link(dacel_out, jdac) /
dac_ls.dac_ls
dac_ss.dac_ss
dac_cao.dac_cao
/;

set dacnel_link(dacnel_out, jdac) /
dac_ls.dac_ls
dac_ss.dac_ss
dac_cao.dac_cao
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

scalar eur2022tousd2005 'Conversion factor from EUR2022 to USD2005';
eur2022tousd2005 = 1.05 / gdp_deflator('2022');

* DAC nameplate capacity
parameter nameplate_capacity(jdac) 'DAC nameplate capacity [GtonC/year]';
nameplate_capacity('dac_ls') = 5 * 1e5 * 1e-9 / c2co2;
nameplate_capacity('dac_ss') = 4000 * 1e-9 / c2co2;
nameplate_capacity('dac_cao') = 1000 * 1e-9 / c2co2;

* Initial total plant cost + conversion from USD2022 to USD2005
parameter dac_inv0(jdac) 'DAC base investment costs in 2005 [T$/GtonC]';
dac_inv0('dac_ls') = 1324 * eur2022tousd2005 * 1e-6 / nameplate_capacity('dac_ls');
dac_inv0('dac_ss') = 22 * eur2022tousd2005 * 1e-6 / nameplate_capacity('dac_ss');
dac_inv0('dac_cao') = 12 * eur2022tousd2005 * 1e-6 / nameplate_capacity('dac_cao');

* The floor cost of DAC (the value is derived from 2050 forecasts for the U.S. CDR policy target)
scalar dac_floor_cost 'DAC floor capital costs [T$/GtonC]';
dac_floor_cost = 100 * 1e-3 * c2co2;

* OEM initial costs of DAC
parameter dac_oem0(jdac) 'DAC operating and maintenance costs until 2020 [T$/GtonC]';
dac_oem0('dac_ls') = (26 + 103) * eur2022tousd2005 * 1e-3 * c2co2;
dac_oem0('dac_ss') = (161 + 204) * eur2022tousd2005 * 1e-3 * c2co2;
dac_oem0('dac_cao') = (23 + 391) * eur2022tousd2005 * 1e-3 * c2co2;

* Updated according to new data
lifetime(jdac,n) = 25; # Lifetime of a DAC plant [year]

* DAC thermal and electricity input
* Data from Sievert et al. (2024)

parameter dac_elec_cons(jdac,t,n) 'Specific Electric Consumption [GJ/tonC]';
dac_elec_cons('dac_ls',t,n) = 1.32 * c2co2;
dac_elec_cons('dac_ss',t,n) = 0.99 * c2co2 + 9.8 / 2 * c2co2;
dac_elec_cons('dac_cao',t,n) = 9 * c2co2;                      

parameter dac_therm_cons(jdac,t,n) 'Specific Thermal Consumption [GJ/tonC]';
dac_therm_cons('dac_ls',t,n) = 5.3 * c2co2;
dac_therm_cons('dac_ss',t,n) = 0;
dac_therm_cons('dac_cao',t,n) = 0;

* DAC growth rate expansion limit
parameter dac_growth_rate(n);
dac_growth_rate(n) = 0.1; # of additional capacities

* DAC free expansion
parameter dac_growth_free(t,n);
dac_growth_free(t,n) = 1e-3 / c2co2 / 5; # Global 1 MtCO2 into GtC

* DAC investments learning rate
parameter dac_learn(jdac) 'DAC investments learning rate';
dac_learn('dac_ls') = 0.096;
dac_learn('dac_ss') = 0.125;
dac_learn('dac_cao') = 0.159;

* DAC OEM learning rate
parameter dac_learn_oem(jdac) 'DAC oem learning rate';
dac_learn_oem('dac_ls') = 0.074;
dac_learn_oem('dac_ss') = 0.074;
dac_learn_oem('dac_cao') = 0.136;

* Regional constraints on the maximum amount of DAC installable
parameter dac_kmax(n) 'Regional DAC capacity maximum [GtonC/year]';
parameter dac_kmax_perc 'Percentage of the regional DAC capacity exploitable';
parameter dac_kmax_ceiling 'Ceiling on the DAC capacity';

* Load the kmax computed from land use and temperature
$gdxin %datapath%data_mod_dac
$loaddc dac_kmax
$gdxin

* Set the percentage and the ceiling 
dac_kmax_perc = 0.1;
dac_kmax_ceiling = 15.9;

* Compute the dac_kmax and unit conversion
dac_kmax(n) = min(dac_kmax(n) * dac_kmax_perc, dac_kmax_ceiling);
dac_kmax(n) = dac_kmax(n) / c2co2;

* Time constraint on the maximum amount of DAC installable
parameter dac_scale_kmax(t) 'Global DAC capacity maximum [GtonC/year]';
* Overall Constraint to follow Soheil's survey
dac_scale_kmax(t) = 7 / c2co2;
dac_scale_kmax(t)$(year(t) le 2070 ) = 4 / c2co2;
dac_scale_kmax(t)$(year(t) le 2050 ) = 2 / c2co2;
dac_scale_kmax(t)$(year(t) le 2040 ) = 1 / c2co2;
dac_scale_kmax(t)$(year(t) le 2030) =  3 * 1e-3 / c2co2;

* DAC facilities capacity factor
parameter dac_cf(jdac) 'DAC capacity factor';
dac_cf('dac_ls') = 0.7;
dac_cf('dac_ss') = 0.825;
dac_cf('dac_cao') = 0.7;

* Load historical values
$gdxin %datapath%data_mod_dac
parameter k_dac_valid(*,jdac,t,n);
$loaddc k_dac_valid
$gdxin

* Storage capacities
parameter capstorreg(n) 'Regional capacity of storage [GtonC]';
parameter totcapstor 'Total capacity of storage [GtonC]';

*------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

* Make delta of dac visible to core_energy 
delta_en(jdac,t,n) = depreciation_rate(jdac);

* Compute the total storage capacity
capstorreg(n) = sum(ccs_stor, ccs_stor_cap_max(n,'%ccs_stor_cap_max%',ccs_stor)) / c2co2;
totcapstor = sum(n, capstorreg(n));

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable OEM_DAC(jdac,t,n) 'Operating and maintenance costs of DAC [T$/GtonC]';
OEM_DAC.l(jdac,t,n) = dac_oem0(jdac);

* Fix historical values. The type of technology is decided according to IEA report and company-specific technologies
K_EN.lo(jdac,t,n) = 0;
K_EN.up(jdac,t,n) = 5;
K_EN.fx(jdac,t,n)$(year(t) le 2020) = 0;
K_EN.fx('dac_ls',t,n)$(year(t) le 2020) = k_dac_valid('ccu_rhc','dac_ls',t,n);
K_EN.fx('dac_ss',t,n)$(year(t) le 2020) = k_dac_valid('ccs_dac','dac_ss',t,n) + k_dac_valid('ccu_rhc','dac_ss',t,n);
K_EN.fx('dac_cao',t,n)$(year(t) le 2025) = k_dac_valid('ccs_dac','dac_cao',t,n);

* Disable DAC (No more investment from 2020 onwards)
$if set nodac I_EN.up(jdac,t,n)$(year(t) ge 2020) = 1e-10;

* Ensure that electricity demand is zero at nodes that are not connected.
QEL_OUT.fx(dacel_out,ices_el,t,n)$(not ices_dac(ices_el)) = 0;

* Constraint the amount of emissions stored by DAC
Q_EMI.up('co2_daccs',t,n) = 0;
Q_EMI.up('co2_dac_heat',t,n) = 0;
Q_EMI.up('co2_dac_heat_ccs',t,n) = 0;
Q_EMI.up('co2_dac_heat_ccu',t,n) = 0;

*------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqcost_emi_sinks_dac_%clt%
eqq_eldac_%clt%
eqq_neldac_%clt%
eqq_emi_dac_%clt%
eqq_emi_dac_heat_%clt%
eq_emi_stor_dac_%clt%
eq_mkt_growth_dac_%clt%
eq_max_dac_%clt%
eq_scl_dac_%clt%

*------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Compute the total cost of emissions
eqcost_emi_sinks_dac_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_EMI('co2_daccs',t,n) =e= sum(jdac, K_EN(jdac,t,n) * OEM_DAC.l(jdac,t,n)) +
        sum(ccs_stor, Q_CCS('co2_daccs',ccs_stor,t,n) * ccs_transp_coeff * c2co2 * 1e-3 * ccs_stor_dist_avg(n,ccs_stor) + 
                    Q_CCS('co2_daccs',ccs_stor,t,n) * ccs_stor_cost(ccs_stor,n) * c2co2); 

* Compute the total electricity needed by DAC
eqq_eldac_%clt%(jdac,dacel_out,t,n)$(mapn_th('%clt%') and dacel_link(dacel_out,jdac))..
    K_EN(jdac,t,n) * dac_elec_cons(jdac,t,n) =e= twh2ej * sum(ices_dac(ices_el), QEL_OUT(dacel_out,ices_el,t,n));

* Compute the total thermal energy needed by DAC
eqq_neldac_%clt%(jdac,dacnel_out,t,n)$(mapn_th('%clt%') and dacnel_link(dacnel_out,jdac))..
    K_EN(jdac,t,n) * dac_therm_cons(jdac,t,n) =e= twh2ej * sum(jneldac, QNEL_OUT(dacnel_out,jneldac,t,n));

* CO2 Sequestration + CO2 Usage = Total CO2 Capture (DAC + Gas)
eqq_emi_dac_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_dac',t,n) =e= - sum(jdac, dac_cf(jdac) * K_EN(jdac,t,n)) + Q_EMI('co2_dac_heat',t,n);

* CO2 captured from DAC's heating
eqq_emi_dac_heat_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_dac_heat',t,n) =e= - sum((dacnel_out,jneldac), QNEL_OUT(dacnel_out,jneldac,t,n)) * emi_st('gas') * ccs_capture_eff('elgasccs');

* Allocation of DAC CCS emissions to storage
eq_emi_stor_dac_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_daccs',t,n) + Q_EMI('co2_dac_heat_ccs',t,n) =e= - sum(ccs_stor, Q_CCS('co2_daccs',ccs_stor,t,n));

* DAC growth constraint
eq_mkt_growth_dac_%clt%(jdac,t,tp1,tp2,n)$(mapn_th2('%clt%') and dac_growth_rate(n))..
    I_EN(jdac,tp1,n) / MCOST_INV(jdac,tp1,n) =l= I_EN(jdac,t,n) / MCOST_INV(jdac,t,n) *
                                        (1 + dac_growth_rate(n))**tlen(t) +
                                        tlen(t) * dac_growth_free(tp1,n) * capstorreg(n) / sum(nn, capstorreg(nn));

* DAC maximum capacity constraint
eq_max_dac_%clt%(t,n)$(mapn_th('%clt%'))..
    sum(jdac, K_EN(jdac,t,n)) =l= dac_kmax(n);

* DAC scaling up capacity constraint
eq_scl_dac_%clt%(t,n)$(mapn_th('%clt%'))..
    sum(jdac, K_EN(jdac,t,n)) =l= max(tlen(t) * dac_growth_free(t,n), dac_scale_kmax(t)) *
                                       capstorreg(n) / sum(nn, capstorreg(nn));

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* Cumulative DAC capital installed over time [GtC]
wcum(jdac,t) = 0;

* Historical values (also includes CCU in the industry sector and RD&D)
wcum('dac_ls',t)$(year(t) le 2020) = sum(n, k_dac_valid('ccu_rhc','dac_ls',t,n));
wcum('dac_ss',t)$(year(t) le 2020) = sum(n, k_dac_valid('ccs_dac','dac_ss',t,n) + k_dac_valid('ccu_rhc','dac_ss',t,n));
wcum('dac_cao',t)$(year(t) le 2025) = sum(n, k_dac_valid('ccs_dac','dac_cao',t,n));

* Projection values
loop((tm1,t)$(pre(tm1,t) and year(t) gt 2020),
    wcum(jdac,t)$(not sameAs(jdac,'dac_cao')) = wcum(jdac,tm1) + tlen(tm1) * sum(n, I_EN.l(jdac,tm1,n) / MCOST_INV.l(jdac,tm1,n));
    wcum(jdac,t)$(sameAs(jdac,'dac_cao') and year(t) gt 2025) = wcum(jdac,tm1) + tlen(tm1) * sum(n, I_EN.l(jdac,tm1,n) / MCOST_INV.l(jdac,tm1,n));
);

* Update the investment cost of DAC
MCOST_INV.fx('dac_ls',t,n)$(year(t) le 2020) = dac_inv0('dac_ls') * (valuein(2020,wcum('dac_ls',tt)) / nameplate_capacity('dac_ls'))**(-dac_learn('dac_ls'));
MCOST_INV.fx('dac_ss',t,n)$(year(t) le 2020) = dac_inv0('dac_ss') * (valuein(2020,wcum('dac_ss',tt)) / nameplate_capacity('dac_ss'))**(-dac_learn('dac_ss'));
MCOST_INV.fx('dac_cao',t,n)$(year(t) le 2020) = dac_inv0('dac_cao') * (valuein(2025,wcum('dac_cao',tt)) / nameplate_capacity('dac_cao'))**(-dac_learn('dac_cao'));
MCOST_INV.fx(jdac,t,n)$(year(t) gt 2020) = max(dac_floor_cost, 
                                        dac_inv0(jdac) * (wcum(jdac,t) / nameplate_capacity(jdac))**(-dac_learn(jdac)));

* Update the OEM cost of DAC
OEM_DAC.fx('dac_ls',t,n)$(year(t) le 2020) = dac_oem0('dac_ls') * (valuein(2020,wcum('dac_ls',tt)) / nameplate_capacity('dac_ls'))**(-dac_learn_oem('dac_ls'));
OEM_DAC.fx('dac_ss',t,n)$(year(t) le 2020) = dac_oem0('dac_ss') * (valuein(2020,wcum('dac_ss',tt)) / nameplate_capacity('dac_ss'))**(-dac_learn_oem('dac_ss'));
OEM_DAC.fx('dac_cao',t,n)$(year(t) le 2020) = dac_oem0('dac_cao') * (valuein(2025,wcum('dac_cao',tt)) / nameplate_capacity('dac_cao'))**(-dac_learn_oem('dac_cao'));
OEM_DAC.fx(jdac,t,n)$(year(t) gt 2020) = dac_oem0(jdac) * (wcum(jdac,t) / nameplate_capacity(jdac))**(-dac_learn_oem(jdac));

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

dac_elec_cons
dac_floor_cost
dac_growth_free
dac_growth_rate
dac_inv0
dac_kmax 
dac_learn
dac_oem0
dac_therm_cons
dacel_out
dacnel_out
ices_dac
jneldac
nameplate_capacity

OEM_DAC

$endif
