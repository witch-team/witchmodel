*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_final_energy.gms
* Final Energy Module
*
* This module computes final energy consumption and associated CO2 emissions
* across demand sectors (commercial, industry, transport, residential,
* agriculture, non_energy).
*
* Key functionalities:
* - Calculates final energy consumption by sector and fuel type (Q_FEN)
* - Aggregates final energy consumption across fuels (Q_FEN_FR)
* - Computes sectoral CO2 emissions from final energy use (Q_EMI_FEN)
* - Applies efficiency factors to align model outputs with validation data
* - Integrates Enerdata MACC curves for potential carbon price-based abatement
* - Calibrates to historical data from WEO (energy) and EDGAR/CEDS (emissions)
* - Handles special treatment for transport sector including road vs non-road
* - Links primary/secondary energy production to final energy consumption
*
* Note: Carbon price-based abatement adjustments are currently disabled
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'


set z_all 'All final energy demand sectors and subsectors' /
agriculture
commercial
industry
non_energy
residential
transport
    road_trans
*    non_road_trans
/;

set z(z_all) 'Final energy demand sectors' /
agriculture
commercial
industry
non_energy
residential
transport
/;
alias(z,z2)

set ener_ab 'Coefficients of enerdata MACCs'/
    a
    b
/;

set fr 'Final energy carriers consumed by demand sectors' /
biogas
coal
gas
oil
trbiofuel
waste
solidbio
electricity
geotherm
heat
solar
/;
alias(fr,fr2)

set fr_exo(fr) 'Final energy carriers with exogenous consumption trajectories' /
biogas
heat
waste
geotherm
solar
/;

set map_nel_fr(fr,j) 'Mapping from final energy carriers to non-electric production technologies (uses Q_IN, excludes road transport)' /
gas.nelgas
oil.neloil
solidbio.nelsolidbio
coal.(nelcoalccs,nelcoaltr)
trbiofuel.(neltrbiofuel,neladvbio)
/;

set map_el_fr(fr,j) 'Mapping from electricity carrier to all electricity generation technologies (uses Q_EN)' /
electricity.(eloil_new,eloil_old,elpc_new,elpc_old,elpc_ccs,elpc_oxy,elcigcc
    elgastr_new,elgastr_old,elgasccs,elnuclear_old,elnuclear_new,elpb_old,elpb_new,elbigcc,
    elhydro_new,elhydro_old,elwindon,elwindoff,elpv,elcsp)
/;

set jfed_tr(jfed) /
    trad_cars_new, trad_cars_old
    trad_stfr_new, trad_stfr_old
/;

set map_fr_fuel_tr(fr,fuel) 'Mapping from final energy carriers to transport fuel types' /
oil.oil
trbiofuel.(trbiofuel,advbiofuel)
/;


set sys /
co2_dmd_commercial
co2_dmd_industry
co2_dmd_residential
co2_dmd_transport
co2_dmd_afofi
co2_dmd_other
/;

set dmd_sys(sys) /
co2_dmd_commercial
co2_dmd_industry
co2_dmd_residential
co2_dmd_transport
co2_dmd_afofi
co2_dmd_other
/;

set map_z_dmd_sys(z,dmd_sys) 'Mapping from demand sectors to CO2 emission categories for calibration' /
industry.co2_dmd_industry
commercial.co2_dmd_commercial
residential.co2_dmd_residential
transport.co2_dmd_transport
agriculture.co2_dmd_afofi
non_energy.co2_dmd_other
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_enerdata'
parameter abat_coef_enerdata(*,*,t,n) 'coefficients of the MACC from Enerdata (abatement ktCO2 on cost $/tCO2)' ;
$loaddc abat_coef_enerdata
$gdxin

$gdxin '%datapath%data_validation.gdx'
parameter q_emi_valid_fen(*,t,n);
$load q_emi_valid_fen=q_emi_valid_ceds
parameter bunk_fen_valid(*,*,t);
$loaddc bunk_fen_valid=bunk_fen_valid_weo
$gdxin

scalar max_macc_cost 'Maximum cost of the Enerdata MACCs'/400/;

scalar c_conv 'consider carbonprice in $/tCO2' ;
c_conv = 1e3 * 12 / 44;

parameters ener_abat(z_all,t,n) 'GHG abatement depending on cprice, from Enerdata curves [ktCO2]'
           ener_coeff(z_all,ener_ab,t,n) 'coefficients of the MACC from Enerdata (abatement ktCO2 on cost $/tCO2)'
           x_max_ener(z_all,t,n) 'cost at which the fitting model is maximum'
           share_abat(z,t,n) 'share of abatement for each final energy sector, considering non road transport'
           share_fen(z,fr,t,n) 'shares of energy consumption for each sector, from WEO'
           q_fen_other_transp(z_all,fr,t,n) 'like q_fen_valid, but with only non road transport sector'
;

* Final Energy efficiency factor
parameter fen_eff(z,fr,t,n) 'Efficiency factor from primary/secondary energy to final energy consumption';

parameter w_tfc(t)  'Total final consumption - Total including international bunkers - WEO definition [TWh]';

*-------------------------------------------------------------------------------
$elseif %phase%=='include_dynamic_calibration_data'

execute_load '%tfpgdx%', fen_eff;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

* Process Enerdata MACC curve coefficients and determine maximum abatement point
ener_coeff(z_all,ener_ab,t,n) = abat_coef_enerdata(z_all,ener_ab,t,n);
x_max_ener(z_all,t,n) = - ener_coeff(z_all,'a',t,n) / (2 * ener_coeff(z_all,'b',t,n));

* Prepare validation data: separate road transport from total transport sector
* q_fen_other_transp will contain non-road transport only for 'transport' sector
q_fen_other_transp(z_all,fr,t,n) = q_fen_valid(z_all,fr,t,n);
q_fen_other_transp('transport',fr,t,n) = q_fen_other_transp('transport',fr,t,n) - q_fen_other_transp('road_trans',fr,t,n);

* Calculate sectoral shares of each energy carrier across all demand sectors
* Shares are frozen at 2020 values for future years to maintain sector structure
share_fen(z,fr,t,n)$(sum(z2,q_fen_other_transp(z2,fr,t,n)) gt 0)=
                         q_fen_other_transp(z,fr,t,n) / sum(z2,q_fen_other_transp(z2,fr,t,n));
share_fen(z,fr,t,n)$(year(t) gt 2020) = valuein(2020, share_fen(z,fr,tt,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable Q_FEN_FR(fr,t,n) 'Final energy consumption for fr energy sources [TWh]';
loadvarbnd(Q_FEN_FR,'(fr,t,n)',1e-5,1e-8,+inf);

positive variable Q_FEN(z,fr,t,n) 'Final energy consumption [TWh]';
loadvarbnd(Q_FEN,'(z,fr,t,n)',1e-5,1e-8,+inf);

positive variable Q_EMI_FEN_FR(z,fr,t,n) 'CO2 emission from final energy sector by fuel [GtC]';
loadvarbnd(Q_EMI_FEN_FR,'(z,fr,t,n)',1e-5,1e-8,+inf);

positive variable Q_EMI_FEN(z,t,n) 'CO2 emission from final energy sector [GtC]';
loadvarbnd(Q_EMI_FEN,'(z,t,n)',1e-5,1e-8,+inf);

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* ============================================================================
* SECTION 1: Calculate potential GHG abatement from Enerdata MACC curves
* ============================================================================
* These calculations determine abatement potential based on carbon price,
* but are currently disabled (see override below)

* Case 1: Carbon price below maximum MACC cost - use quadratic formula
* Abatement = a*price + b*price^2
ener_abat(z_all,t,n)$(not tfix(t) and (carbonprice(t,n) * c_conv le max_macc_cost) and (carbonprice(t,n) gt 1e-8)) =
                        ener_coeff(z_all,'a',t,n)*carbonprice(t,n) * c_conv+
                        ener_coeff(z_all,'b',t,n)*(carbonprice(t,n) * c_conv)**2;

* Case 2: Carbon price exceeds maximum MACC cost and curve maximum - use linear extrapolation
* Prevents unrealistic abatement levels by linearizing beyond max_macc_cost
ener_abat(z_all,t,n)$(not tfix(t) and (carbonprice(t,n) * c_conv gt max_macc_cost) and (x_max_ener(z_all,t,n) gt max_macc_cost) and (carbonprice(t,n) gt 1e-8)) =
                        (ener_coeff(z_all,'a',t,n) + 2 * max_macc_cost * ener_coeff(z_all,'b',t,n)) * carbonprice(t,n) * c_conv -
                        ener_coeff(z_all,'b',t,n) * max_macc_cost**2;

* Case 3: Carbon price exceeds curve maximum (but below max_macc_cost) - cap at maximum
* Use the peak value of the quadratic curve to avoid negative abatement
ener_abat(z_all,t,n)$(not tfix(t) and (x_max_ener(z_all,t,n) gt 0) and x_max_ener(z_all,t,n) lt max_macc_cost and carbonprice(t,n) * c_conv gt x_max_ener(z_all,t,n) and (carbonprice(t,n) gt 1e-8)) =
                        ener_coeff(z_all,'a',t,n) * x_max_ener(z_all,t,n)+
                        ener_coeff(z_all,'b',t,n) * x_max_ener(z_all,t,n) * x_max_ener(z_all,t,n);

* Case 4: No carbon price or negligible - minimal abatement
ener_abat(z_all,t,n)$(not tfix(t) and (carbonprice(t,n) lt 1e-8 or carbonprice(t,n) eq na)) = 1e-8;

* Adjust transport sector to exclude road transport (which is handled separately)
ener_abat('transport',t,n)$((not tfix(t)) and (ener_abat('transport',t,n) gt 1e-8)) = ener_abat('transport',t,n) - ener_abat('road_trans',t,n);

* OVERRIDE: Disable carbon price-based abatement adjustments
* Set to 0 to use model's optimization without external MACC constraints
ener_abat(z_all,t,n) = 0;

* Calculate sectoral abatement shares (currently inactive due to override above)
share_abat(z,t,n)$(not tfix(t)) = 0;
loop((t,n)$((not tfix(t)) and (smax(z, ener_abat(z,t,n)) gt 1e-8)),
    share_abat(z,t,n) = ener_abat(z,t,n) / sum(z2,ener_abat(z2,t,n));
);

* ============================================================================
* SECTION 2: Calculate aggregate final energy consumption by carrier (Q_FEN_FR)
* ============================================================================
* Aggregate energy from production technologies to final energy carriers
* Links upstream energy production (Q_IN, Q_EN) to downstream consumption

* Sum fuel inputs from non-electric technologies and electricity generation
Q_FEN_FR.l(fr,t,n)$(not tfix(t)) = sum(jfed$map_nel_fr(fr,jfed), sum(fuel$csi(fuel,jfed,t,n), Q_IN.l(fuel,jfed,t,n))) +
                                   sum(j$map_el_fr(fr,j), Q_EN.l(j,t,n));

* Special treatment for solid biomass: include traditional biomass conversion
Q_FEN_FR.l('solidbio',t,n)$(not tfix(t)) = sum(jfed$map_nel_fr('solidbio',jfed), Q_IN.l('solidbio',jfed,t,n)) +
                                           Q_IN.l('trbiomass','neltrbiomass',t,n);

* Exclude QEL_OUT so that it is allocated to the right sectors later.
Q_FEN_FR.l('electricity',t,n)$(not tfix(t)) = Q_FEN_FR.l('electricity',t,n) - 
                                              sum((el_out,ices_el), QEL_OUT.l(el_out,ices_el,t,n));

* ============================================================================
* SECTION 3: Distribute energy consumption across demand sectors (Q_FEN)
* ============================================================================

* Distribute aggregate carrier consumption to sectors using predefined shares
Q_FEN.l(z,fr,t,n)$(not tfix(t)) = Q_FEN_FR.l(fr,t,n) * share_fen(z,fr,t,n);

* Apply abatement shares to redistribute consumption across sectors
* (Currently inactive since share_abat = 0)
Q_FEN.l(z,fr,t,n)$(sum(z2,Q_FEN.l(z2,fr,t,n) gt 0) and not tfix(t)) =
        Q_FEN.l(z,fr,t,n) * (1 - share_abat(z,t,n)) * sum(z2,Q_FEN.l(z2,fr,t,n)) / sum(z2,Q_FEN.l(z2,fr,t,n) * (1-share_abat(z2,t,n)));

* ============================================================================
* SECTION 4: Apply efficiency factors and add road transport back
* ============================================================================
* Only execute outside dynamic calibration phase

$ifthen.x not set dynamic_calibration

* Transport sector: apply efficiency to non-road transport, then add road transport energy
Q_FEN.l('transport',fr,t,n)$(not tfix(t)) = fen_eff('transport',fr,t,n) * Q_FEN.l('transport',fr,t,n) +
                        sum(fuel$map_fr_fuel_tr(fr,fuel), sum(jfed_tr,Q_IN.l(fuel,jfed_tr,t,n)));

* Add electricity for electric vehicles to transport sector
Q_FEN.l('transport','electricity',t,n)$(not tfix(t)) = fen_eff('transport','electricity',t,n) * Q_FEN.l('transport','electricity',t,n) +
                        sum(ices_el, QEL_OUT.l('edv_new',ices_el,t,n) + QEL_OUT.l('edv_old',ices_el,t,n) +
                                QEL_OUT.l('edv_stfr_new',ices_el,t,n) + QEL_OUT.l('edv_stfr_old',ices_el,t,n));

* Add electricity for dac and ew to non-energy sector
Q_FEN.l('non_energy','electricity',t,n)$(not tfix(t)) = fen_eff('non_energy','electricity',t,n) * Q_FEN.l('non_energy','electricity',t,n) +
                        sum(ices_el, QEL_OUT.l('dac_ls',ices_el,t,n) + QEL_OUT.l('dac_ss',ices_el,t,n) +
                                QEL_OUT.l('dac_cao',ices_el,t,n) + QEL_OUT.l('ew',ices_el,t,n));

* Add electricity for h2 and e-fuel production to industry sector
Q_FEN.l('industry','electricity',t,n)$(not tfix(t)) = fen_eff('industry','electricity',t,n) * Q_FEN.l('industry','electricity',t,n) +
                        sum(ices_el, QEL_OUT.l('h2_pem',ices_el,t,n) + QEL_OUT.l('h2_soec',ices_el,t,n) +
                                QEL_OUT.l('rhc_pem',ices_el,t,n) + QEL_OUT.l('rhc_soec',ices_el,t,n));

* Add electricity for digitalisation to commercial sector
*Q_FEN.l('commercial','electricity',t,n)$(not tfix(t)) = fen_eff('commercial','electricity',t,n) * Q_FEN.l('commercial','electricity',t,n) +
*                        sum(ices_el, QEL_OUT.l('digit',ices_el,t,n));

* Other sectors: apply efficiency factors to align model with validation data
Q_FEN.l(z,fr,t,n)$(not tfix(t) and not sameas(z,'transport')) = Q_FEN.l(z,fr,t,n) * fen_eff(z,fr,t,n); 

* Override with historical data for calibration period (≤2020)
Q_FEN.l(z,fr,t,n)$(not tfix(t) and (year(t) le 2020) and not sameas(z,'transport')) = q_fen_other_transp(z,fr,t,n);

* Freeze exogenous carriers at 2020 values for future years
Q_FEN.l(z,fr_exo,t,n)$(not tfix(t) and (year(t) > 2020)) = valuein(2020, Q_FEN.l(z,fr_exo,tt,n));

$endif.x 

* ============================================================================
* SECTION 5: Calculate CO2 emissions from final energy consumption
* ============================================================================

* Standard sectors: calculate emissions from fuel combustion, accounting for CCS
Q_EMI_FEN_FR.l(z,fr,t,n)$(not tfix(t)) = (sum((jfed,fuel)$(map_nel_fr(fr,jfed) and csi(fuel,jfed,t,n)), 
                                             Q_IN.l(fuel,jfed,t,n) * emi_st(fuel) * (1 - ccs_capture_eff(jfed)) *
                                             share_fen(z,fr,t,n))
                                         );

* Transport sector: emissions from non-road + road transport vehicles
Q_EMI_FEN_FR.l('transport',fr,t,n)$(not tfix(t)) = (sum((jfed,fuel)$(map_nel_fr(fr,jfed) and csi(fuel,jfed,t,n)),
                                                       Q_IN.l(fuel,jfed,t,n) * emi_st(fuel) * (1 - ccs_capture_eff(jfed)) *
                                                       share_fen('transport',fr,t,n)) +
                                                       sum((fuel,jfed)$(map_fr_fuel_tr(fr,fuel) and csi(fuel,jfed,t,n) and (jfrt(jfed) or jveh(jfed))),
                                                       Q_IN.l(fuel,jfed,t,n) * emi_st(fuel))
                                                   );

* Apply abatement shares to emissions (currently inactive since share_abat = 0)
Q_EMI_FEN_FR.l(z,fr,t,n)$((not tfix(t)) and sum(z2,Q_EMI_FEN_FR.l(z2,fr,t,n) gt 0)) =
        Q_EMI_FEN_FR.l(z,fr,t,n) * (1 - share_abat(z,t,n)) * sum(z2,Q_EMI_FEN_FR.l(z2,fr,t,n)) / sum(z2,Q_EMI_FEN_FR.l(z2,fr,t,n) * (1 - share_abat(z2,t,n)));

* Apply calibration factors to match EDGAR/CEDS validation data
$ifthen.x not set dynamic_calibration
Q_EMI_FEN_FR.l(z,fr,t,n)$(not tfix(t)) = Q_EMI_FEN_FR.l(z,fr,t,n) * sum(dmd_sys$map_z_dmd_sys(z,dmd_sys),emi_sys(dmd_sys,t,n));
Q_EMI_FEN.l(z,t,n) = sum(fr,Q_EMI_FEN_FR.l(z,fr,t,n));
$endif.x 

* ============================================================================
* SECTION 6: Calculate total final consumption (WEO definition)
* ============================================================================
* Total = sectoral consumption + international bunkers (aviation, shipping)
w_tfc(t) = sum((z,fr,n), Q_FEN.l(z,fr,t,n)) + sum((f,n,jfed)$jbunk(jfed), Q_IN.l(f,jfed,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='dynamic_calibration'

* Account for efficiency loss in Q_FEN according to WEO value
fen_eff(z,fr,t,n)$(not tfix(t)) = 1;
fen_eff(z,fr,t,n)$(not tfix(t) and Q_FEN.l(z,fr,t,n) ne 0 and year(t) le 2020) = q_fen_other_transp(z,fr,t,n) / Q_FEN.l(z,fr,t,n);
fen_eff(z,fr,t,n)$(sameas(z,'transport') and Q_FEN_FR.l(fr,t,n) * share_fen(z,fr,t,n) ne 0 and year(t) le 2020) = q_fen_other_transp(z,fr,t,n) / (Q_FEN_FR.l(fr,t,n) * share_fen(z,fr,t,n));
fen_eff(z,fr,t,n)$(not tfix(t) and (valuein(2020, fen_eff(z,fr,tt,n)) ne 0) and year(t) gt 2020) = valuein(2020, fen_eff(z,fr,tt,n));
fen_eff(z,fr,t,n)$(not tfix(t) and (valuein(2020, fen_eff(z,fr,tt,n)) ne 0) and year(t) ge 2050 and fen_eff(z,fr,t,n) gt 1) = 1;
fen_eff(z,fr,t,n)$(not tfix(t) and (valuein(2020, fen_eff(z,fr,tt,n)) ne 0) and year(t) gt 2020 and year(t) lt 2050 and fen_eff(z,fr,t,n) gt 1) = 1 + (min(2,valuein(2020, fen_eff(z,fr,tt,n))) - 1) * (year(t) - 2050) / (2015 - 2050) ;
fen_eff(z,fr,t,n)$(not tfix(t) and fen_eff(z,fr,t,n) gt 2) = 2;
fen_eff(z,fr,t,n)$(not tfix(t) and fen_eff(z,fr,t,n) lt 0.5) = 0.5;

Q_FEN.l(z,fr,t,n)$(not tfix(t) and not sameas(z,'transport')) = Q_FEN.l(z,fr,t,n) * fen_eff(z,fr,t,n);
Q_FEN.l(z,fr,t,n)$(not tfix(t) and (year(t) le 2020) and not sameas(z,'transport')) = q_fen_other_transp(z,fr,t,n);
* For transport, apply fen_eff only to non-road transport
Q_FEN.l('transport',fr,t,n)$(not tfix(t)) = fen_eff('transport',fr,t,n) * Q_FEN.l('transport',fr,t,n) +
                        sum(fuel$map_fr_fuel_tr(fr,fuel), sum(jfed_tr,Q_IN.l(fuel,jfed_tr,t,n)));
* Add electricity from electric vehicles
Q_FEN.l('transport','electricity',t,n)$(not tfix(t)) = fen_eff('transport','electricity',t,n) * Q_FEN.l('transport','electricity',t,n) +
                        sum(ices_el, QEL_OUT.l('edv_new',ices_el,t,n) + QEL_OUT.l('edv_old',ices_el,t,n) +
                                QEL_OUT.l('edv_stfr_new',ices_el,t,n) + QEL_OUT.l('edv_stfr_old',ices_el,t,n));
Q_FEN.l(z,fr_exo,t,n)$(not tfix(t) and (year(t) > 2020)) = valuein(2020,Q_FEN.l(z,fr_exo,tt,n));

* Calibration to EDGAR CO2 sectoral emissions (CEDS)
emi_sys(dmd_sys,t,n)$(not tfix(t)) = 1;
emi_sys(dmd_sys,t,n)$(not tfix(t) and year(t) le 2020 and sum((fr,z)$map_z_dmd_sys(z,dmd_sys), Q_EMI_FEN_FR.l(z,fr,t,n)) ne 0) = q_emi_valid_fen(dmd_sys,t,n) / sum((fr,z)$map_z_dmd_sys(z,dmd_sys),Q_EMI_FEN_FR.l(z,fr,t,n));
emi_sys(dmd_sys,t,n)$(not tfix(t) and year(t) gt 2020 and valuein(2020, emi_sys(dmd_sys,tt,n)) ne 0) = valuein(2020, emi_sys(dmd_sys,tt,n));

Q_EMI_FEN_FR.l(z,fr,t,n)$(not tfix(t)) = Q_EMI_FEN_FR.l(z,fr,t,n) * sum(dmd_sys$map_z_dmd_sys(z,dmd_sys), emi_sys(dmd_sys,t,n));
Q_EMI_FEN.l(z,t,n)$(not tfix(t)) = sum(fr,Q_EMI_FEN_FR.l(z,fr,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'

fen_eff

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfix1var(Q_FEN_FR,'(fr,t,n)')
tfixvar(Q_FEN,'(z,fr,t,n)')
tfixvar(Q_EMI_FEN,'(z,t,n)')
tfixvar(Q_EMI_FEN_FR,'(z,fr,t,n)')

tfixpar(ener_abat,'(z_all,t,n)')
tfixpar(share_abat,'(z,t,n)')
tfixpar(fen_eff,'(z,fr,t,n)')
tfixpar(share_abat,'(z,t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

*sets
z_all
z
map_nel_fr
map_el_fr
map_fr_fuel_tr

*parameters
ener_abat
share_abat
q_fen_valid
share_fen
q_fen_other_transp
w_tfc

*VARIABLES
Q_FEN_FR
Q_FEN
Q_EMI_FEN_FR
Q_EMI_FEN


$endif
