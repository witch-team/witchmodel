*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/pol_scenmip.gms
* Scenario MIP scenarios implementation
*
* Usage: --policy=scenmip --scen=H --baseline=sspx
* Requirement:
*  - `make clean && make bau_ssp1 bau_ssp3`
*
* - Implemented scenarios (recommended ssp*, other ssps):
*   - H (ssp3*):
*     - Baseline projection, no climate policy after 2025
*-------------------------------------------------------------------------------

* - To implement:
*   - M, ML, L, VL, LN
*
* - Require * Use CEDS data for air quality calibration to mitigate harmonization issues
* -> $setglobal aq_calib_ceds
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

$if not %n%=="witch17" $abort 'ERROR: pol_scenmip require n mapping is witch17'

$setglobal baugdx results_%baseline%_bau

* Ensure SSP1 is coupled with low demand
*$if %baseline%=='ssp1' $setglobal low_demand

* Ensure SSP1 is coupled with higher demand
*$if %baseline%=='ssp3' $setglobal higher_demand

* High Emissions
* High emission scenario to explore potential high-end impacts
$if %scen%=='H' $setglobal tfix 5
$if %scen%=='H' $setglobal fixgdx results_ssp2_M
$if %scen%=='H' $setglobal baugdx results_%baseline%_bau
$if %scen%=='H' $setglobal no_retirement_before_year 2050

* Medium Emissions
* Medium emission scenario consistent with current policies
$if %scen%=='M' $setglobal tfix 5
$if %scen%=='M' $setglobal fixgdx results_ssp2_curpol
$if %scen%=='M' $setglobal pol_current
$if %scen%=='M' $setglobal current_keep_effort

* High low Emissions
* Scenario with delayed increase in mitigation effort, insufficient to meet Paris Agreement objectives
$if %scen%=='HL' $setglobal tfix 13
$if %scen%=='HL' $setglobal fixgdx results_%baseline%_H
$if %scen%=='HL' $setglobal bunker_mitigation 0.1
$if %scen%=='HL' $setglobal cdr_ew
$if %scen%=='HL' $setglobal cbudget 2800
$if %scen%=='HL' $setglobal taxstart 14
$if %scen%=='HL' $setglobal cbudget_find ctax_lin
$if %scen%=='HL' $setglobal ctax_initial (10*1e-3*c2co2/gdp_deflator('2010'))
*$if %scen%=='HL' $setglobal elec_non_road 0.66
*$if %scen%=='HL' $setglobal elec_non_road_start_year 2065
*$if %scen%=='HL' $setglobal elec_non_road_target_year 2100

* Medium low Emissions
* Scenario with delayed increase in mitigation effort, insufficient to meet Paris Agreement objectives
$if %scen%=='ML' $setglobal tfix 8
$if %scen%=='ML' $setglobal fixgdx results_%baseline%_M
$if %scen%=='ML' $setglobal pol_current
$if %scen%=='ML' $setglobal bunker_mitigation 0.1
$if %scen%=='ML' $setglobal cdr_ew
$if %scen%=='ML' $setglobal cbudget 1800
$if %scen%=='ML' $setglobal taxstart 9
$if %scen%=='ML' $setglobal cbudget_find ctax_lin
$if %scen%=='ML' $setglobal ctax_initial (100*1e-3*c2co2/gdp_deflator('2010'))
$if %scen%=='ML' $setglobal maxbiomass
$if %scen%=='ML' $setglobal sustain_pv_inv
$if %scen%=='ML' $setglobal elec_non_road 0.4
$if %scen%=='ML' $setglobal elec_non_road_start_year 2040
$if %scen%=='ML' $setglobal elec_non_road_target_year 2100

* Low Emissions
* Scenario consistent with staying likely below 2°C
* 2030 should be lower as in line with ndc
$if %scen%=='L' $setglobal tfix 5
$if %scen%=='L' $setglobal fixgdx results_ssp2_M
$if %scen%=='L' $setglobal pol_current
$if %scen%=='L' $setglobal no_retirement_before_year 2030
$if %scen%=='L' $setglobal enable_rhc
$if %scen%=='L' $setglobal cdr_ew
$if %scen%=='L' $setglobal cbudget 950
$if %scen%=='L' $setglobal taxstart 6
$if %scen%=='L' $setglobal bunker_mitigation 0.1
$if %scen%=='L' $setglobal cbudget_find ctax_lvl
$if %scen%=='L' $setglobal maxbiomass
$if %scen%=='L' $setglobal sustain_pv_inv
$if %scen%=='L' $setglobal elec_non_road 0.5
$if %scen%=='L' $setglobal elec_non_road_start_year 2025
$if %scen%=='L' $setglobal elec_non_road_target_year 2100

* Very Low (VL): very low emissions, low overshoot
* Scenario consistent with limiting warming to 1.5°C by 2100 AD with limited overshoot
* (as low as plausible) of 1.5 °C during the 21st century
$if %scen%=='VL' $setglobal tfix 5
$if %scen%=='VL' $setglobal fixgdx results_ssp2_M
$if %scen%=='VL' $setglobal pol_current
$if %scen%=='VL' $setglobal no_retirement_before_year 2025
$if %scen%=='VL' $setglobal enable_rhc
$if %scen%=='VL' $setglobal cdr_ew
*$if %scen%=='VL' $setglobal cbudget 675
*$if %scen%=='VL' $setglobal netzero
*$if %scen%=='VL' $setglobal taxstart 6
$if %scen%=='VL' $setglobal bunker_mitigation 0.1
$if %scen%=='VL' $setglobal lubaseline ssp1_lussp1
*$if %scen%=='VL' $setglobal cbudget_find ctax_lvl
$if %scen%=='VL' $setglobal maxbiomass
$if %scen%=='VL' $setglobal dec_neloil
$if %scen%=='VL' $setglobal sustain_pv_inv
$if %scen%=='VL' $setglobal elec_non_road 0.6
$if %scen%=='VL' $setglobal elec_non_road_start_year 2025
$if %scen%=='VL' $setglobal elec_non_road_target_year 2100


* Low-to-Negative (LN): very low emissions, high overshoot
* Scenario with similar end-of-century temperature impact to VL,
* but with less aggressive near-term mitigation and large reliance on
* net negative emissions, resulting in a higher overshoot.
$if %scen%=='LN' $setglobal tfix 6
$if %scen%=='LN' $setglobal fixgdx results_%baseline%_M
$if %scen%=='LN' $setglobal pol_current
$if %scen%=='LN' $setglobal no_retirement_before_year 2030
$if %scen%=='LN' $setglobal enable_rhc
$if %scen%=='LN' $setglobal cdr_ew
$if %scen%=='LN' $setglobal cbudget 800
$if %scen%=='LN' $setglobal taxstart 7
$if %scen%=='LN' $setglobal bunker_mitigation 0.1
$if %scen%=='LN' $setglobal cbudget_find ctax_lin
$if %scen%=='LN' $setglobal ctax_initial (25*1e-3*c2co2/gdp_deflator('2010'))
$if %scen%=='LN' $setglobal maxbiomass
$if %scen%=='LN' $setglobal sustain_pv_inv
$if %scen%=='LN' $setglobal elec_non_road 0.6
$if %scen%=='LN' $setglobal elec_non_road_start_year 2030
$if %scen%=='LN' $setglobal elec_non_road_target_year 2100

* Additionnal policy flags
* Additionnal algo flags
*$setglobal admm_adaptive_penalty
$setglobal converged_if_all feasible

* Use CEDS data for air quality calibration to mitigate harmonization issues
$setglobal aq_calib_ceds

* Nameout
$setglobal nameout '%baseline%_%scen%'
$if set test_run $setglobal nameout '%baseline%_%scen%_testrun'
$setglobal outgdx results_%nameout%

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

$ifthen.cb set cbudget
set ierr / ctax, target /;
$endif.cb

set eharm_fossil(eharm) 'Emissions-related entities with Harmsen macc curves' /
ch4_coal
ch4_oil
ch4_gas
n2o_tra
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter netco2(t);

$ifthen.cb set cbudget

* Tax algorithm
scalar ctax_var;
scalar ctax_target_lhs /0/;
scalar ctax_target_rhs /%cbudget%/;

* Initial value
ctax_var = 0.25;
$if %cbudget_find%=='ctax_lvl' ctax_var = 0.25;
$if %cbudget_find%=='ctax_gwt' ctax_var = 5;
$if %cbudget_find%=='ctax_lin' ctax_var = 0.1;
$if %scen%=='HL' ctax_var = 0.1;
$if %scen%=='ML' ctax_var = 0.013;
$if %scen%=='LN' ctax_var = 0.06;
$if %scen%=='L' ctax_var = 0.71;

** Upper bounds on emissions
*$gdxin '%uppergdx%'
*variable Q_EMI_UP(e,t,n);
*$loaddc Q_EMI_UP=Q_EMI
*$gdxin

$endif.cb


* Carbon Tax
parameter ctax_global(t) 'Carbon tax main trajectory [T$/GtCe]';

* NDC carbon price in 2030 based on ndc run
parameter ctax_ndc_2030(*,n) 'Carbon tax NDC equivalent';

parameter ctax_current_2025(n) 'Carbon tax current policies in 2025';
ctax_current_2025('brazil') = 1;
ctax_current_2025('canada') = 5;
ctax_current_2025('china') = 3;
ctax_current_2025('europe') = 25;
ctax_current_2025('india') = 3;
ctax_current_2025('indonesia') = 0;
ctax_current_2025('jpnkor') = 6;
ctax_current_2025('laca') = 6;
ctax_current_2025('mena') = 0;
ctax_current_2025('mexico') = 3;
ctax_current_2025('oceania') = 3;
ctax_current_2025('sasia') = 0;
ctax_current_2025('seasia') = 1;
ctax_current_2025('southafrica') = 5;
ctax_current_2025('ssa') = 1;
ctax_current_2025('te') = 3;
ctax_current_2025('usa') = 8;
* Convert [USD/tCO2] -> [T$/GtCe]
ctax_current_2025(n) = ctax_current_2025(n) * 1e-3 * c2co2;

* NDC carbon price in 2030 based on ndc run
parameter ctax_ndc_2030(*,n) 'Carbon tax NDC equivalent';
ctax_ndc_2030('ssp2', 'brazil') = 25;
ctax_ndc_2030('ssp2', 'canada') = 40;
ctax_ndc_2030('ssp2', 'china') = 15;
ctax_ndc_2030('ssp2', 'europe') = 120;
ctax_ndc_2030('ssp2', 'india') = 5;
ctax_ndc_2030('ssp2', 'indonesia') = 30;
ctax_ndc_2030('ssp2', 'jpnkor') = 30;
ctax_ndc_2030('ssp2', 'laca') = 25;
ctax_ndc_2030('ssp2', 'mena') = 10;
ctax_ndc_2030('ssp2', 'mexico') = 30;
ctax_ndc_2030('ssp2', 'oceania') = 85;
ctax_ndc_2030('ssp2', 'sasia') = 10;
ctax_ndc_2030('ssp2', 'seasia') = 10;
ctax_ndc_2030('ssp2', 'southafrica') = 10;
ctax_ndc_2030('ssp2', 'ssa') = 5;
ctax_ndc_2030('ssp2', 'te') = 5;
ctax_ndc_2030('ssp2', 'usa') = 50;
* Convert [USD/tCO2] -> [T$/GtCe]
ctax_ndc_2030('%baseline%',n) = ctax_ndc_2030('%baseline%',n) * 1e-3 * c2co2;

* NDC carbon tax growth rate
parameter ndc_ctax_gr(n) 'NDC Policies - Extrapolation tax growth rate [%/yr]';
ndc_ctax_gr(n) = 0.25;
ndc_ctax_gr(n)$oecd(n) = 0.75;

* Projection of ctax_ndc_2030
parameter ctax_reg(t,n) 'Carbon tax NDC equivalent';
ctax_reg(t,n)$(year(t) ge 2030) = ctax_ndc_2030('%baseline%',n) * (1 + ndc_ctax_gr(n) / 100)**(year(t) - 2030);

* transition parameter
parameter ctax_reg_trans(t,n) 'Ctax transition from reg to global';
ctax_reg_trans(t,n) = 0;

* macro to compute the logistic transition
$macro logi_trans(yr1,yr2) 1/(1+exp(-(-0.005*(yr2-yr1)+0.55)*(year(t)-((yr1+yr2)/2))));

parameter netco2(t);
parameter ctax_r1(e_tax,t,n);
scalar budget_co2_2020_2100 /0/ ;
scalar budget_co2_2020_2100_noneg /0/ ;
* Module-secific sets
set nzt_find(t);
scalar nzt;
scalar ctax_initial;
$if set ctax_initial ctax_initial = %ctax_initial%;

scalar sustain_pv_inv /0.9/;

*-------------------------------------------------------------------------------
$elseif %phase%=='policy'

* Default setup
to_run(normal_run) = yes;
trading_t(c_mkt,t,n) = no;
emi_cap(t,n) = 500;

* Fix CH4 gas abatement in Canada
ABAT_FRAC.up('ch4_gas',t,n)$(year(t) le 2100 and sameas(n,'canada')) = max(0.8, ABAT_FRAC.up('ch4_gas',t,n) * 1.1);

$ifthen.cb set bunker_mitigation

* Decrease emissions in BUNKERS to reflect shift in the system not yet implemented
emi_sys('co2_bunk_air',t,n)$(not tfix(t) and year(t) ge 2030 and year(t) le 2060) = emi_sys('co2_bunk_air',t,n) * ( 1 * ((2060 - year(t))/(2060-2030)) + %bunker_mitigation% * ((year(t)-2030)/(2060-2030)) );
emi_sys('co2_bunk_sea',t,n)$(not tfix(t) and year(t) ge 2030 and year(t) le 2060) = emi_sys('co2_bunk_sea',t,n) * ( 1 * ((2060 - year(t))/(2060-2030)) + %bunker_mitigation% * ((year(t)-2030)/(2060-2030)) );
emi_sys('co2_bunk_air',t,n)$(not tfix(t) and year(t) gt 2060) = emi_sys('co2_bunk_air',t,n) * %bunker_mitigation%;
emi_sys('co2_bunk_sea',t,n)$(not tfix(t) and year(t) gt 2060) = emi_sys('co2_bunk_sea',t,n) * %bunker_mitigation%;

$endif.cb

* CDR NARRATIVES

* VL
* - Maximum primary energy biomass (100-160EJ)
* - Maximum Land Cover|Cropland|Biomass (400 Mha)
* Very small amount of EW.

* CCS: - cumulative 1460 GtCO2
*      - Annual 5GtC02 (->regional split gidden)

* Other
*      - Max in 15 GtCO2

*  CH4 AFLO -> cluprice => cluprice_nonco2 = 200, cluprice_co2 = 500

ctax(e_tax,t,n) = 0;

$ifthen.x %scen%=='HL'
errtol('oil') = 0.02;
$endif.x

* No Growth constraint after 2100
mkt_growth_rate(jinv,t,n)$(year(t) gt 2100) = 0;

* Short-term feasibility
* windon
mkt_growth_rate('elwindon',t,n)$(not tfix(t) and year(t) le 2040) = 0.001;
mkt_growth_rate('elwindon',t,'china')$(not tfix(t) and year(t) le 2040) = 0.001;
K_EN.up('elwindon',t,n)$(not tfix(t) and year(t) le 2030) = 0.6;
mkt_growth_rate('elwindoff',t,'india')$(not tfix(t) and year(t) eq 2020) = 0.2;
mkt_growth_rate('elwindon',t,'te')$(not tfix(t) and year(t) eq 2030) = 0.2;

$ifthen.x %scen%=='VL'
errtol('oil') = 0.007;
$endif.x

* Enhanced weathering limits
ew_avail_land_frac(n) = 0.5;
$ifthen.ew %scen%=='VL'
ew_avail_land_frac(n) = 0.2;
$endif.ew
$ifthen.ew %scen%=='HL'
ew_avail_land_frac(n) = 0.5;
$endif.ew
$ifthen.ew %scen%=='ML'
ew_avail_land_frac(n) = 0.7;
$endif.ew
$ifthen.ew %scen%=='L'
$if %baseline%=='ssp2' ew_avail_land_frac(n) = 0.6;
$endif.ew

aqemif_el_ssp(aqe,j_el,t,n,ssp)$(not tfix(t)) = aqemif_el_ssp_pol(aqe,j_el,t,n,'%scen%',ssp);
aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,ssp)$(not tfix(t)) = aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'%scen%',ssp);

$ifthen.sc %scen%=='ML'

aqemif_el_ssp(aqe,j_el,t,n,ssp)$(not tfix(t)) = aqemif_el_ssp_pol(aqe,j_el,t,n,'M',ssp);
aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,ssp)$(not tfix(t)) = aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'M',ssp);

$endif.sc

$ifthen.pv %scen%=='H'
sustain_pv_inv = 0.66;
$endif.pv

* Electrification of non-road transport
$ifthen.xx set elec_non_road

$if not set elec_non_road_start_year $setglobal elec_non_road_start_year 2020
$if not set elec_non_road_target_year $setglobal elec_non_road_target_year 2050

share_fen('transport','electricity',t,n)$(year(t) ge %elec_non_road_target_year%) = %elec_non_road%;

* Interpolate between 2020 and 2050
share_fen('transport','electricity',t,n)$(year(t) gt %elec_non_road_start_year% and
                                          year(t) lt %elec_non_road_target_year%) =
   valuein(%elec_non_road_start_year%,share_fen('transport','electricity',tt,n)) +
   (%elec_non_road% - valuein(%elec_non_road_start_year%,share_fen('transport','electricity',tt,n))) *
   (year(t) - %elec_non_road_start_year%) /
   (%elec_non_road_target_year% - %elec_non_road_start_year%);

parameter sum_shares(t,n);
sum_shares(t,n) = sum(fr, share_fen('transport',fr,t,n));
parameter sum_shares_2020(n);
sum_shares_2020(n) = sum(fr, valuein(2020,share_fen('transport',fr,tt,n)));

share_fen('transport',fr,t,n)$(year(t) gt %elec_non_road_start_year%) =
          share_fen('transport',fr,t,n) /
          sum_shares(t,n) *
          sum_shares_2020(n);

$endif.xx

parameter mac_mul_inertia(t) 'Multiplier for inertia on MAC curve';
mac_mul_inertia(t) = 1;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eq_solar_st_real2030_%clt%
eq_solar_st_real2030_inv_%clt%
eqq_en_mu_nor_2025_%clt%
eqq_fgases_hfc_%clt%
$if set dec_neloil eqq_neloil_2050_%clt%
*$if set dec_neloil $if %baseline%=='ssp1' eqq_emioutoil_2050_%clt%
*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Minimum global solar capacity constraint
* Ensures total PV + CSP capacity across all regions is at least 2500 GW from 2030 onwards
eq_solar_st_real2030_%clt%(t,n)$(mapn_th('%clt%') and year(t) ge 2030 and year(t) le 2100 and not sameas("jpnkor",n))..
   K_EN('elpv', t, n) =g= 4 * valuein(2020, K_EN.l('elpv',t,n))/valuein(2020, sum(nn, K_EN.l('elpv',t,nn)));                                                                      # Minimum threshold

eq_solar_st_real2030_inv_%clt%(t,tp1,tp2,n)$(mapn_th2('%clt%') and year(t) le 2100)..
   I_EN('elpv', tp1, n) / MCOST_INV.l('elpv', tp1, n) =g= sustain_pv_inv * I_EN('elpv', t, n) / MCOST_INV.l('elpv', t, n);                                                                      # Minimum threshold

* 95% minimum utilization until retirement year
eqq_en_mu_nor_2025_%clt%(jel,jfed,t,n)$(mapn_th('%clt%') and sameas(jfed,jel) and
                                   (csi('coal',jfed,t,n) > 0 or csi('gas',jfed,t,n) > 0 or
                                    csi('oil',jfed,t,n) > 0 or csi('solidbio',jfed,t,n) > 0) and
                                   (not jel_own_mu(jel)) and
                                   year(t) eq 2025)..
    Q_EN(jel,t,n) =g= 0.95 * mu(jel,t,n) * K_EN(jel,t,n);

$ifthen.x set dec_neloil
eqq_neloil_2050_%clt%(t,tp1,n)$(mapn_th1('%clt%') and year(t) ge 2050 and year(t) le 2110)..
    Q_IN('oil','neloil',tp1,n) =l= 0.95 * Q_IN('oil','neloil',t,n);

*$ifthen.xx %baseline%=='ssp1'
*eqq_emioutoil_2050_%clt%(t,tp1,n)$(mapn_th1('%clt%') and year(t) ge 2050 and year(t) le 2110)..
*    Q_EMI_OUT('oil',tp1,n) =l= 1.05 * Q_EMI_OUT('oil',t,n);
*$endif.xx

$endif.x

eqq_fgases_hfc_%clt%(t,tp1,n)$(mapn_th1('%clt%') and year(tp1) ge 2020 and not sameas(n,"canada") and not sameas(n,"europe") and not sameas(n,"oceania"))..
    Q_EMI('hfc',tp1,n) =g= 0.9 * Q_EMI('hfc',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='before_nashloop'

$ifthen.p set cbudget

*---
if(sameas(to_run,'r1'),

* Activate target threshold [GtC]
errtol('target') = 1;
$if %scen%=='L' errtol('target') = 1.5;
$if %scen%=='LN' errtol('target') = 2;
errtol('ctax') = 1e3;

* Indicate initial carbon tax
put errdat;
$if %cbudget_find%=='ctax_lin' put '>>>>> Initial slope =', (ctax_var):8:2, ' $/tC/yr.'/;
$if %cbudget_find%=='ctax_gwt' put '>>>>> Initial growth rate =', (ctax_var):8:2, ' %.'/;
$if %cbudget_find%=='ctax_lvl' put '>>>>> Initial ctax =', (ctax_var*1e3):8:2, ' $/tC.'/;
);

$endif.p

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* Reduce CH4 aggressive abatement in Low scenarios (L,LN,VL)
$ifthen.ch4 %scen%=='L'
$ifthen.ssp2 %baseline%=='ssp2'
mac_mul_inertia(t)$(year_range(2030,2100)) = 5 + (3 - 5) * (year(t) - 2030) / (2100 - 2030);
mac_inertia(eharm,t)$(not tfix(t)) = mac_inertia(eharm,t) * mac_mul_inertia(t);
ABAT_FRAC.up(eharm,t,n)$(year(t) eq 2030 and not (sameas(n,'canada') or sameas(n,'mexico'))) =
                min(valuein(2025,ABAT_FRAC.l(eharm,tt,n)) * 0.5, max_abate(eharm,t,n) * 0.7);
ABAT_FRAC.up(eharm_fossil,t,n)$(year(t) eq 2030 and sameas(n,'mexico')) =
                min(valuein(2025,ABAT_FRAC.l(eharm_fossil,tt,n)) * 0.5, max_abate(eharm_fossil,t,n) * 0.7);
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2030) = max_abate(eharm,t,n) * 0.5;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2035) = max_abate(eharm,t,n) * 0.4;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2040) = max_abate(eharm,t,n) * 0.25;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2050) = max_abate(eharm,t,n) * 0.1;
$endif.ssp2
$ifthen.ssp1 %baseline%=='ssp1'
mac_mul_inertia(t)$(year_range(2030,2100)) = 3 + (2 - 3) * (year(t) - 2030) / (2100 - 2030);
mac_inertia(eharm_fossil,t)$(not tfix(t)) = mac_inertia(eharm_fossil,t) * mac_mul_inertia(t);
ABAT_FRAC.up(eharm,t,n)$(year(t) eq 2030 and not (sameas(n,'canada') or sameas(n,'mexico'))) =
              min(valuein(2025,ABAT_FRAC.l(eharm,tt,n)) * 1.01,max_abate(eharm,t,n) * 0.7);
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2030) = max_abate(eharm,t,n) * 0.55;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2035) = max_abate(eharm,t,n) * 0.4;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2040) = max_abate(eharm,t,n) * 0.3;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2050) = max_abate(eharm,t,n) * 0.1;
$endif.ssp1
$endif.ch4

$ifthen.ch4 %scen%=='LN'
$ifthen.ssp2 %baseline%=='ssp2'
mac_mul_inertia(t)$(year_range(2035,2100)) = 5 + (3 - 5) * (year(t) - 2035) / (2100 - 2035);
mac_inertia(eharm,t)$(not tfix(t)) = mac_inertia(eharm,t) * mac_mul_inertia(t);
ABAT_FRAC.up(eharm,t,n)$(year(t) eq 2035 and not (sameas(n,'canada') or sameas(n,'brazil') or sameas(n,'mexico'))) =
                min(valuein(2030,ABAT_FRAC.l(eharm,tt,n)) * 0.5, max_abate(eharm,t,n) * 0.7);
ABAT_FRAC.up(eharm_fossil,t,n)$(year(t) eq 2035) =
                min(valuein(2030,ABAT_FRAC.l(eharm_fossil,tt,n)) * 0.5, max_abate(eharm_fossil,t,n) * 0.7);
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2040) = max_abate(eharm,t,n) * 0.6;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2045) = max_abate(eharm,t,n) * 0.5;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2050) = max_abate(eharm,t,n) * 0.4;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2060) = max_abate(eharm,t,n) * 0.25;
$endif.ssp2
$ifthen.ssp1 %baseline%=='ssp1'
mac_mul_inertia(t)$(year_range(2035,2100)) = 3 + (2 - 3) * (year(t) - 2035) / (2100 - 2035);
mac_inertia(eharm_fossil,t)$(not tfix(t)) = mac_inertia(eharm_fossil,t) * mac_mul_inertia(t);
ABAT_FRAC.up(eharm,t,n)$(year(t) eq 2035 and not (sameas(n,'canada') or sameas(n,'mexico'))) =
              min(valuein(2030,ABAT_FRAC.l(eharm,tt,n)) * 1.01,max_abate(eharm,t,n) * 0.7);
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2040) = max_abate(eharm,t,n) * 0.7;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2045) = max_abate(eharm,t,n) * 0.6;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2050) = max_abate(eharm,t,n) * 0.5;
ABAT_FRAC.up(eharm,t,n)$(year(t) gt 2060) = max_abate(eharm,t,n) * 0.4;
$endif.ssp1
$endif.ch4


$ifthen.p set cbudget

* Compute Net-Zero pathway at global level
netco2(t)$(sum(n, Q_EMI.l('co2',t,n) ge 0)) = sum(n, Q_EMI.l('co2',t,n));
netco2(t)$(sum(n, Q_EMI.l('co2',t,n) lt 0)) = 0;

budget_co2_2020_2100 = sum(t$(year(t) eq 2020), sum(n,Q_EMI.l('co2',t,n))) * c2co2 * 3 + # (2020-2022)
                       sum(t$(year(t) ge 2025 and year(t) le 2095), sum(n,Q_EMI.l('co2',t,n))) * c2co2 * 5 + # 2023-2097
                       sum(t$(year(t) eq 2100), sum(n,Q_EMI.l('co2',t,n))) * c2co2 * 3; # (2098-2100)

budget_co2_2020_2100_noneg = sum(t$(year(t) eq 2020), netco2(t)) * c2co2 * 3 + # (2020-2022)
                             sum(t$(year(t) ge 2025 and year(t) le 2095), netco2(t)) * c2co2 * 5 + # 2023-2097
                             sum(t$(year(t) eq 2100), netco2(t)) * c2co2 * 3; # (2098-2100)

ctax_target_lhs = budget_co2_2020_2100

if(mod(ord(siter),5) eq 0 ,

put errdat;
put '> 2020-2100 Carbon budget [GtCO2]:', ctax_target_lhs:8:2;
put /
putclose errdat;
);

allerr(run,siter,'target')$(ctax_target_rhs>0) = abs(ctax_target_lhs - ctax_target_rhs);

$ifthen.cf %cbudget_find%=="ctax_lvl"

if((ord(siter) gt 1) and (ctax_target_rhs > 0),
if(stop_nash ne 1,
if(((abs(ctax_target_lhs-ctax_target_rhs)>errtol('target')) or (ord(siter) lt 10)),
    ctax_var = ctax_var * ( min((5000 - ctax_target_rhs) / max((5000 - ctax_target_lhs), 1), 3) )**2.2;
);
);
);

abort$(ctax_var > 25) 'Stop because ctax_var is too high';

allerr(run,siter,'ctax') = ctax_var;

* Compute tax trajectory
ctax_global(t) = 0;
ctax_global(t)$(tperiod(t) eq %taxstart%) = ctax_var;
ctax_global(t)$(tperiod(t) gt %taxstart%) = ctax_var * ((sum(nn,Q.l('cc',t,nn)) / sum(nn, l(t,nn))) /
                                                       (sum(nn,Q.l('cc','%taxstart%',nn)) / sum(nn,l('%taxstart%',nn)))
                                                      )**(eta) *
                                                      ((stpf(t)/stpf('%taxstart%'))**(-1));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 0)) = ctax_global(t) * (1-(0.5));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 1)) = ctax_global(t) * (1-(0.5*0.5));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 2)) = ctax_global(t) * (1-(0.5*0.5*0.5));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 3)) = ctax_global(t) * (1-(0.5*0.5*0.5*0.5));
ctax_global(t)$(year(t) gt 2110) = valuein(2110, ctax_global(tt));

$elseif.cf %cbudget_find%=="ctax_gwt"

if((ord(siter) gt 1) and (ctax_target_rhs > 0),
if(stop_nash ne 1,
if(((abs(ctax_target_lhs-ctax_target_rhs)>errtol('target')) or (ord(siter) lt 10)),
    ctax_var = ctax_var * ( min((5000 - ctax_target_rhs) / max((5000 - ctax_target_lhs), 1), 3) )**2.2;
);
);
);

*abort$(ctax_var > 30) 'Stop because ctax_var is too high (>25%)';

allerr(run,siter,'ctax') = ctax_var;

* Compute tax trajectory
ctax_global(t) = 0;
ctax_global(t)$(tperiod(t) eq %taxstart%) = ctax_initial;
ctax_global(t)$(tperiod(t) gt %taxstart%) = ctax_initial * ((1+ctax_var/100)**(year(t)-(%taxstart%*5+2000)));
ctax_global(t)$(year(t) gt 2100) = valuein(2100, ctax_global(tt));

$elseif.cf %cbudget_find%=="ctax_lin"

if((ord(siter) gt 1) and (ctax_target_rhs > 0),
if(stop_nash ne 1,
if(((abs(ctax_target_lhs-ctax_target_rhs)>errtol('target')) or (ord(siter) lt 10)),
    ctax_var = ctax_var * ( min((5000 - ctax_target_rhs) / max((5000 - ctax_target_lhs), 1), 3) )**2.2;
);
);
);

allerr(run,siter,'ctax') = ctax_var;

* Compute tax trajectory
ctax_global(t) = 0;
ctax_global(t)$(tperiod(t) eq %taxstart%) = ctax_initial;
ctax_global(t)$(tperiod(t) gt %taxstart%) = ctax_initial + ctax_var * (year(t) - (%taxstart%*5+2000));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 0)) = ctax_global(t) * (1-(0.66));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 1)) = ctax_global(t) * (1-(0.66*0.66));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 2)) = ctax_global(t) * (1-(0.66*0.66*0.66));
ctax_global(t)$(tperiod(t) eq (%taxstart% + 3)) = ctax_global(t) * (1-(0.66*0.66*0.66*0.66));
ctax_global(t)$(year(t) gt 2130) = valuein(2130, ctax_global(tt));

$endif.cf

$endif.p

* L
$ifthen.L %scen%=='L'

$ifthen.cb not set cbudget
* Define carbon tax in USD/GtCO2
ctax_global('6') = 50 * 1e-3 * c2co2 / gdp_deflator('2010'); # NDC Bump
ctax_global('7') = 60 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('8') = 135 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('9') = 250 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('10') = 350 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('11') = 440 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('12') = 520 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('13') = 630 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('14') = 700 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('15') = 770 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('16') = 825 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('17') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('18') = 680 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('19') = 540 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('20') = 400 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('21') = 400 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('22') = 400 * 1e-3 * c2co2 / gdp_deflator('2010');
$endif.cb

* Transition
ctax_reg_trans(t,n)$(oecd(n)) = logi_trans(2030,2050);
ctax_reg_trans(t,n)$(not oecd(n)) = logi_trans(2030,2060);
ctax_reg_trans(t,'ssa') = logi_trans(2030,2080);
ctax_reg_trans(t,'india') = logi_trans(2030,2075);
ctax_reg_trans(t,'sasia') = logi_trans(2030,2070);
ctax_reg_trans(t,'seasia') = logi_trans(2030,2070);

* Compute tax
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) le ctax_global(t)) =
                      ctax_reg(t,n) * (1 - ctax_reg_trans(t,n)) + ctax_reg_trans(t,n) * ctax_global(t);
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) gt ctax_global(t)) = ctax_reg(t,n);
ctax(e_tax,t,n)$(year(t) gt 2110) = valuein(2110,ctax_reg(t,n));

* Limit some sectors
cluprice_cap(t,n) = 200 / gdp_deflator('2010') * 1e-3 * c2co2; # 300$/tCO2eq in 2010 USD
ctax('co2_daccs',t,n) = min(200 / gdp_deflator('2010') * 1e-3 * c2co2, ctax('co2_daccs',t,n) );

* Default maximum annual CCS Injection Rate
ccs_max_inj_rate(t,n)$(year(t) le 2110) = 8 / c2co2; # GtCO2/yr
ccs_max_inj_rate(t,n)$(year(t) le 2050 ) = 4 / c2co2; # GtCO2/yr
* Region allocation according to storage estimates from Gidden et al. (2025)
ccs_max_inj_rate(t,n) = ccs_max_inj_rate(t,n) * ccs_stor_max_gidden('prudent_limit','total',n) /
                                                sum(nn,ccs_stor_max_gidden('prudent_limit','total',nn));

$endif.L

* H
$ifthen.H %scen%=='H'

* Keep pace of investment in 2025 and 2030
I_EN.lo('elpc_new',t,n)$(year(t) eq 2025) = valuein(2020,I_EN.l('elpc_new',tt,n));
I_EN.lo('eloil_new',t,n)$(year(t) eq 2025) = valuein(2020,I_EN.l('eloil_new',tt,n));
I_EN.lo('elgastr_new',t,n)$(year(t) eq 2025) = valuein(2020,I_EN.l('elgastr_new',tt,n));

I_EN.lo('elpc_new',t,n)$(year(t) eq 2030) = valuein(2020,I_EN.l('elpc_new',tt,n));
I_EN.lo('eloil_new',t,n)$(year(t) eq 2030) = valuein(2020,I_EN.l('eloil_new',tt,n));
I_EN.lo('elgastr_new',t,n)$(year(t) eq 2030) = valuein(2020,I_EN.l('elgastr_new',tt,n));

* Policy reversal

K_EN.lo('elpc_new',t,n)$(year(t) eq 2030) = valuein(2020,K_EN.l('elpc_new',tt,n) + K_EN.l('elpc_old',tt,n) * 1) - K_EN.l('elpc_old',t,n)$(year(t) eq 2030);
*K_EN.lo('eloil_new',t,n)$(year(t) eq 2030) = valuein(2020,K_EN.l('eloil_new',tt,n)+K_EN.l('eloil_old',tt,n)) - K_EN.l('eloil_old',t,n)$(year(t) eq 2030);
K_EN.lo('elgastr_new',t,n)$(year(t) eq 2030) = valuein(2020,K_EN.l('elgastr_new',tt,n)+K_EN.l('elgastr_old',tt,n)) - K_EN.l('elgastr_old',t,n)$(year(t) eq 2030);

K_EN.lo('elpc_new',t,n)$(year(t) eq 2035) = K_EN.lo('elpc_new',t,n)$(year(t) eq 2030);
K_EN.lo('elgastr_new',t,n)$(year(t) eq 2035) = K_EN.lo('elgastr_new',t,n)$(year(t) eq 2030);

K_EN.lo('elpc_new',t,n)$(year(t) eq 2040) = K_EN.lo('elpc_new',t,n)$(year(t) eq 2030);
K_EN.lo('elgastr_new',t,n)$(year(t) eq 2040) = K_EN.lo('elgastr_new',t,n)$(year(t) eq 2030);


mkt_growth_rate('elwindon',t,n)$(year(t) ge 2020) = 0.005;
mkt_growth_rate('elpv',t,n)$(year(t) ge 2030) = 0.005;
mkt_growth_rate('elcsp',t,n)$(year(t) ge 2020) = 0.001;
mkt_growth_rate('elcsp',t,n)$(year(t) ge 2035) = 0.005;
$endif.H

$ifthen.H %scen%=='M'

mkt_growth_rate('elwindon',t,n)$(year(t) ge 2020) = 0.05;

$endif.H


* HL
$ifthen.HL %scen%=='HL'

* Transition
ctax_reg_trans(t,n)$(oecd(n)) = logi_trans(2050,2050);
ctax_reg_trans(t,n)$(not oecd(n)) = logi_trans(2050,2090);
ctax_reg_trans(t,'ssa') = logi_trans(2050,2110);
ctax_reg_trans(t,'india') = logi_trans(2050,2100);
ctax_reg_trans(t,'sasia') = logi_trans(2050,2105);
ctax_reg_trans(t,'seasia') = logi_trans(2050,2105);

* Compute tax
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) le ctax_global(t)) =
                      ctax_reg(t,n) * (1 - ctax_reg_trans(t,n)) + ctax_reg_trans(t,n) * ctax_global(t);
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) gt ctax_global(t)) = ctax_reg(t,n);
ctax(e_tax,t,n)$(year(t) gt 2110) = valuein(2110,ctax_reg(t,n));

* Limit some sectors
cluprice_cap(t,n) = 500 / gdp_deflator('2010') * 1e-3 * c2co2; # 300$/tCO2eq in 2010 USD
ctax('co2_daccs',t,n) = min(800 / gdp_deflator('2010') * 1e-3 * c2co2, ctax('co2_daccs',t,n) );

$endif.HL

* ML
$ifthen.ML %scen%=='ML'

* Transition
ctax_reg_trans(t,n)$(oecd(n)) = logi_trans(2040,2050);
ctax_reg_trans(t,n)$(not oecd(n)) = logi_trans(2040,2090);
ctax_reg_trans(t,'ssa') = logi_trans(2040,2110);
ctax_reg_trans(t,'india') = logi_trans(2040,2100);
ctax_reg_trans(t,'sasia') = logi_trans(2040,2105);
ctax_reg_trans(t,'seasia') = logi_trans(2040,2105);

* Compute tax
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) le ctax_global(t)) =
                      ctax_reg(t,n) * (1 - ctax_reg_trans(t,n)) + ctax_reg_trans(t,n) * ctax_global(t);
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) gt ctax_global(t)) = ctax_reg(t,n);
ctax(e_tax,t,n)$(year(t) gt 2110) = valuein(2110,ctax_reg(t,n));

* Limit some sectors
cluprice_cap(t,n) = 500 / gdp_deflator('2010') * 1e-3 * c2co2; # 300$/tCO2eq in 2010 USD
ctax('co2_daccs',t,n) = min(500 / gdp_deflator('2010') * 1e-3 * c2co2, ctax('co2_daccs',t,n) );

* No investment in fossil power plant non ccs after 2050
I_EN.up('elpc_new',t,n)$(year(t) gt 2040) = 1e-8;
I_EN.up('eloil_new',t,n)$(year(t) gt 2040) = 1e-8;
I_EN.up('elgastr_new',t,n)$(year(t) gt 2040) = 1e-8;

$endif.ML

* LN
$ifthen.LN %scen%=='LN'

ctax(e_tax,t,n) = 0;

* Transition
ctax_reg_trans(t,n)$(oecd(n)) = logi_trans(2030,2050);
ctax_reg_trans(t,n)$(not oecd(n)) = logi_trans(2030,2060);
ctax_reg_trans(t,'ssa') = logi_trans(2030,2080);
ctax_reg_trans(t,'india') = logi_trans(2030,2075);
ctax_reg_trans(t,'sasia') = logi_trans(2030,2070);
ctax_reg_trans(t,'seasia') = logi_trans(2030,2070);

* Compute tax
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) le ctax_global(t)) =
                      ctax_reg(t,n) * (1 - ctax_reg_trans(t,n)) + ctax_reg_trans(t,n) * ctax_global(t);
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) gt ctax_global(t)) = ctax_reg(t,n);
ctax(e_tax,t,n)$(year(t) gt 2110) = valuein(2110,ctax_reg(t,n));

* Limit some sectors
cluprice_cap(t,n) = 500 / gdp_deflator('2010') * 1e-3 * c2co2; # 300$/tCO2eq in 2010 USD
ctax('co2_daccs',t,n) = min(400 / gdp_deflator('2010') * 1e-3 * c2co2, ctax('co2_daccs',t,n) );

* No investment in fossil power plant non ccs after 2050
I_EN.up('elpc_new',t,n)$(year(t) gt 2040) = 1e-8;
I_EN.up('eloil_new',t,n)$(year(t) gt 2040) = 1e-8;
I_EN.up('elgastr_new',t,n)$(year(t) gt 2040) = 1e-8;

$endif.LN

* VL
$ifthen.VL %scen%=='VL'

$ifthen.cb not set cbudget

* Define carbon tax in USD/GtCO2
ctax_global('6') = 5 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('7') = 75 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('8') = 450 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('9') = 700 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('10') = 933 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('11') = 1200 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('12') = 1250 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('13') = 1100 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('14') = 1000 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('15') = 600 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('16') = 500 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('17') = 450 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('19') = 500 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('20') = 550 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('21') = 550 * 1e-3 * c2co2 / gdp_deflator('2010');
*ctax_global('22') = 550 * 1e-3 * c2co2 / gdp_deflator('2010');

ctax_global('15') = 1000 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('16') = 1000 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('17') = 1050 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('18') = 1100 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('19') = 1150 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('20') = 1150 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('21') = 1100 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('22') = 1100 * 1e-3 * c2co2 / gdp_deflator('2010');



$ifthen.ssp %baseline%=='ssp1'
ctax_global('6') = 12 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('7') = 150 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('8') = 400 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('9') = 670 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('10') = 933 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('11') = 1200 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('12') = 1250 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('13') = 1100 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('14') = 800 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('15') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('16') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('17') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('18') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('19') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('20') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('21') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
ctax_global('22') = 750 * 1e-3 * c2co2 / gdp_deflator('2010');
$endif.ssp

$endif.cb

* Transition
ctax_reg_trans(t,n)$(oecd(n)) = logi_trans(2030,2040);
ctax_reg_trans(t,n)$(not oecd(n)) = logi_trans(2030,2050);
ctax_reg_trans(t,'ssa') = logi_trans(2030,2060);
ctax_reg_trans(t,'india') = logi_trans(2030,2055);
ctax_reg_trans(t,'sasia') = logi_trans(2030,2050);
ctax_reg_trans(t,'seasia') = logi_trans(2030,2050);

* Compute tax
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) le ctax_global(t)) =
                      ctax_reg(t,n) * (1 - ctax_reg_trans(t,n)) + ctax_reg_trans(t,n) * ctax_global(t);
ctax(e_tax,t,n)$(not tfix(t) and ctax_reg(t,n) gt ctax_global(t)) = ctax_reg(t,n);
ctax(e_tax,t,n)$(year(t) gt 2110) = valuein(2110,ctax_reg(t,n));

* Limit some sectors
cluprice_cap(t,n) = 500 / gdp_deflator('2010') * 1e-3 * c2co2; # 300$/tCO2eq in 2010 USD
ctax('co2_daccs',t,n) = min(250 / gdp_deflator('2010') * 1e-3 * c2co2, ctax('co2_daccs',t,n) );

* Default maximum annual CCS Injection Rate
ccs_max_inj_rate(t,n)$(year(t) le 2110) = 5 / c2co2; # GtCO2/yr
ccs_max_inj_rate(t,n)$(year(t) le 2050 ) = 4 / c2co2; # GtCO2/yr
* Region allocation according to storage estimates from Gidden et al. (2025)
ccs_max_inj_rate(t,n) = ccs_max_inj_rate(t,n) * ccs_stor_max_gidden('prudent_limit','total',n) /
                                                sum(nn,ccs_stor_max_gidden('prudent_limit','total',nn));

* No investment in fossil power plant non ccs after 2050
I_EN.up('elpc_new',t,n)$(year(t) gt 2040) = 1e-8;
I_EN.up('eloil_new',t,n)$(year(t) gt 2040) = 1e-8;
I_EN.up('elgastr_new',t,n)$(year(t) gt 2040) = 1e-8;

$endif.VL

* Limit enhanced weathering to 0.1 GtCO2/yr before 2050
* Q_EMI.lo('co2_ew',t,n)$(year(t) le 2050) = - 0.1 / c2co2;

$ifthen.p set cbudget

if((sameas(to_run,'r1')),

* Save carbon tax
ctax_r1(e_tax,t,n) = ctax(e_tax,t,n);

carbonprice(t,n)$(not tfix(t)) = ctax('ch4_ffi',t,n);

);

cluprice(t,n)$(not tfix(t) and ctax_r1('co2_afolu',t,n)) = ctax_r1('co2_afolu',t,n);
cluprice(t,n)$(not tfix(t) and ctax('co2_afolu',t,n) > 0) = ctax('co2_afolu',t,n);
cluprice(t,n)$trading_t('nip',t,n) = CPRICE.l('nip',t);

* Land-use emission tax is capped at cluprice_cap
cluprice(t,n) = min(cluprice(t,n), cluprice_cap(t,n));
ctax(e_tax_lu,t,n) = cluprice(t,n);


$else.p

* Land-use emission tax is capped at cluprice_cap
cluprice(t,n) = min(ctax('co2_afolu',t,n), cluprice_cap(t,n));
ctax(e_tax_lu,t,n) = cluprice(t,n);

$endif.p

$ifthen.mb set maxbiomass
* Limit biomass production to 170 EJ/yr
Q_FUEL.up('biomass',t,n)$(not tfix(t) and year(t) le 2120) = (120 + (year(t)-2000) * 0.5) / twh2ej *
                   valuein(2015, Q_FUEL.l('biomass',tt,n) / sum(nn, Q_FUEL.l('biomass',tt,nn)));
Q_FUEL.up('biomass',t,'ssa')$(not tfix(t) and year(t) le 2120) = Q_FUEL.up('biomass',t,'ssa') * 1.5;
$endif.mb

* ccs_max_inj_rate Harmonization before 2050
* Warszawski et al., 2021 	2050 	7
ccs_max_inj_rate(t,n)$(year(t) le 2050) = min(7 / c2co2 * ccs_stor_max_gidden('prudent_limit','total',n) /
                                                sum(nn,ccs_stor_max_gidden('prudent_limit','total',nn)),
                                                ccs_max_inj_rate(t,n));
* Kazlou et al., 2024 	2040 	4.3
ccs_max_inj_rate(t,n)$(year(t) le 2040) = min(4.3 / c2co2 * ccs_stor_max_gidden('prudent_limit','total',n) /
                                                sum(nn,ccs_stor_max_gidden('prudent_limit','total',nn)),
                                                ccs_max_inj_rate(t,n));

* Override contraint on annual CCS injection rate
Q_EMI.lo('ccs',t,n) = - ccs_max_inj_rate(t,n);

* Lower non-co2 ctax as mac-curves are too efficient
ctax(e_tax,t,n)$(not tfix(t) and map_e('hfc',e_tax))= ctax(e_tax,t,n) * 0.1;
ctax(e_tax,t,n)$(not tfix(t) and map_e('ch4',e_tax)) = ctax(e_tax,t,n) * 0.25;
ctax(e_tax,t,n)$(not tfix(t) and map_e('n2o',e_tax)) = ctax(e_tax,t,n) * 0.5;

*-------------------------------------------------------------------------------
$elseif %phase%=='after_nashloop'

$ifthen.p set cbudget

* Compute Net-Zero pathway at global level
netco2(t)$(sum(n, Q_EMI.l('co2',t,n) ge 0)) = sum(n, Q_EMI.l('co2',t,n));
netco2(t)$(sum(n, Q_EMI.l('co2',t,n) lt 0)) = 0;

budget_co2_2020_2100 = sum(t$(year(t) eq 2020), sum(n,Q_EMI.l('co2',t,n))) * c2co2 * 3 + # (2020-2022)
                       sum(t$(year(t) ge 2025 and year(t) le 2095), sum(n,Q_EMI.l('co2',t,n))) * c2co2 * 5 + # 2023-2097
                       sum(t$(year(t) eq 2100), sum(n,Q_EMI.l('co2',t,n))) * c2co2 * 3; # (2098-2100)

budget_co2_2020_2100_noneg = sum(t$(year(t) eq 2020), netco2(t)) * c2co2 * 3 + # (2020-2022)
                             sum(t$(year(t) ge 2025 and year(t) le 2095), netco2(t)) * c2co2 * 5 + # 2023-2097
                             sum(t$(year(t) eq 2100), netco2(t)) * c2co2 * 3; # (2098-2100)

put errdat;
$if %cbudget_find%=='ctax_lin' put '> Final slope =', (ctax_var):8:2, ' $/tC/yr.'/;
$if %cbudget_find%=='ctax_gwt' put '> Final growth rate =', (ctax_var):8:2, ' %.'/;
$if %cbudget_find%=='ctax_lvl' put '> Final ctax =', (ctax_var*1e3):8:2, ' $/tC.'/;
put '> 2020-2100 Carbon budget [GtCO2]:', budget_co2_2020_2100:8:2, '(Target: ', ctax_target_rhs:8:2, ')'/;
putclose errdat;

$endif.p

*-------------------------------------------------------------------------------
$endif
