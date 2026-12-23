*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_airquality.gms
* Air Quality
*  - Energy-related emissions from activites (fuel consumption)
*  - Non-energy emissions from regression from other modules, where available,
*    extrapolated otherwise
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

$if set ap_feedback $setglobal solve_airquality

* Define the air quality baseline (ssp)
$setglobal aqbaseline %baseline%

* Use CEDS data for air quality calibration to mitigate harmonization issues
$setglobal aq_calib_ceds

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set conf /
  'mod_airquality'.'enabled'
/;

* set scen_aqlimits 'LIMITS air quality scenarios' /
*     CLE # Current legislation emissions control
*     SLE # Stringent legislation emissions control
*     MFR # Maximum feasible reduction (imputable to technological limit)
* /;

set scen_aqlimits 'Air quality scenarios' /
     L 
     M 
     LN 
     VL 
     H 
     ML 
     HL
/;

set aqsec 'emissions sectors' /
        domtra # Domestic Transportation
        trasea # International shipping
        traair # Aviation
        nrgced # Power Plants, Energy Conversion, Extraction, and Distribution
        solven # Solvents
        wastes # Waste (landfills, wastewater, non-energy incineration)
        indcpr # Industry (combustion & processing)
        rsdcom # Residential and Commercial and AFOFI
        agrwbf # Agriculture waste burning on fields
        agrars # Agriculture (Animals, Rice, & Soil)
        grabrn # Grassland burning
        fstbrn # Forest burning
    /;
alias(aqsec,aaqsec);

set j 'Energy Technology Sectors' /
    neloil_out
/;

set aqe 'Air Quality Emissions' /
    SO2 # Sulfur emissions
    BC  # Black carbon
    OC  # Organic carbon
    NH3 # Ammoniac
    CO  # Carbon monoxide
    VOC # Volatile organic compound (Non methanous)
    NOx # Nitrogen oxides (NO and NO2)
/;

set map_z_aqsec(z_all,aqsec) 'Mapping between demand sectors and AQ sectors'/
    commercial.rsdcom
    industry.indcpr
    transport.domtra
    residential.rsdcom
    agriculture.rsdcom 
    road_trans.domtra
/;

set j_el(j) 'Subset of energy sectors' /
    elpc_new
    elpc_old
    elpb_new
    elpb_old
    elbigcc
    elcigcc
    elpc_ccs
    elpc_oxy
    eloil
    elgastr
    elgasccs
    neloil_out
/;

set j_nel(j) 'Subset of non-energy sectors' /
    neloil
    nelgas
    nelcoalccs
    nelcoaltr
    neltrbiomass
    neladvbio
    neltrbiofuel
    ldv_oil
    ldv_biomass
    frt_oil
    frt_biomass
/;

set exo_aqsec(aqsec) 'AQ sectors to be set exogenously';
exo_aqsec(aqsec) = YES$((sum(z_all, 1$map_z_aqsec(z_all,aqsec)) = 0) and not (sameas(aqsec,'nrgced')));

alias(z, zz); # alias of demand sector set for normalization

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Load air quality data
$gdxin '%datapath%data_mod_air_quality.gdx'

parameter aqemif_el_ssp_pol(aqe,j_el,t,n,scen_aqlimits,ssp) 'Emissions Factors for electricity production sectors [kt/PJ/yr]';
* emission factors are given pollutant by pollutant because they are
* disaggregated separately, with specific weights
parameter aqemif_el_ssp_nh3(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_nh3
aqemif_el_ssp_pol("NH3",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_nh3(j_el,t,n,scen_aqlimits,ssp);
parameter aqemif_el_ssp_nox(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_nox
aqemif_el_ssp_pol("NOx",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_nox(j_el,t,n,scen_aqlimits,ssp);
parameter aqemif_el_ssp_bc(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_bc
aqemif_el_ssp_pol("BC",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_bc(j_el,t,n,scen_aqlimits,ssp);
parameter aqemif_el_ssp_oc(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_oc
aqemif_el_ssp_pol("OC",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_oc(j_el,t,n,scen_aqlimits,ssp);
parameter aqemif_el_ssp_so2(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_so2
aqemif_el_ssp_pol("SO2",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_so2(j_el,t,n,scen_aqlimits,ssp);
parameter aqemif_el_ssp_voc(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_voc
aqemif_el_ssp_pol("VOC",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_voc(j_el,t,n,scen_aqlimits,ssp);
parameter aqemif_el_ssp_co(j_el,t,n,scen_aqlimits,ssp);
$loaddc aqemif_el_ssp_co 
aqemif_el_ssp_pol("CO",j_el,t,n,scen_aqlimits,ssp) = aqemif_el_ssp_co(j_el,t,n,scen_aqlimits,ssp);

parameter aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,scen_aqlimits,ssp) 'Emissions Factors for final energy sectors [kt/PJ/yr]';
parameter aqemif_fen_ssp_nh3(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_nh3
aqemif_fen_ssp_pol("NH3",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_nh3(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
parameter aqemif_fen_ssp_nox(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_nox
aqemif_fen_ssp_pol("NOx",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_nox(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
parameter aqemif_fen_ssp_bc(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_bc
aqemif_fen_ssp_pol("BC",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_bc(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
parameter aqemif_fen_ssp_oc(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_oc
aqemif_fen_ssp_pol("OC",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_oc(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
parameter aqemif_fen_ssp_so2(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_so2
aqemif_fen_ssp_pol("SO2",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_so2(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
parameter aqemif_fen_ssp_voc(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_voc
aqemif_fen_ssp_pol("VOC",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_voc(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
parameter aqemif_fen_ssp_co(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);
$loaddc aqemif_fen_ssp_co 
aqemif_fen_ssp_pol("CO",j_nel,z_all,fr,t,n,scen_aqlimits,ssp) = aqemif_fen_ssp_co(j_nel,z_all,fr,t,n,scen_aqlimits,ssp);


* define emission factors for power generation with CCS
aqemif_el_ssp_pol(aqe,'elpc_ccs',t,n,scen_aqlimits,'%aqbaseline%') = aqemif_el_ssp_pol(aqe,'elcigcc',t,n,scen_aqlimits,'%aqbaseline%');
aqemif_el_ssp_pol(aqe,'elpc_oxy',t,n,scen_aqlimits,'%aqbaseline%') = aqemif_el_ssp_pol(aqe,'elcigcc',t,n,scen_aqlimits,'%aqbaseline%');
aqemif_el_ssp_pol(aqe,'elgasccs',t,n,scen_aqlimits,'%aqbaseline%') = 0.05 * aqemif_el_ssp_pol(aqe,'elgastr',t,n,scen_aqlimits,'%aqbaseline%');

* ensure emission factor monotonicity after 2025
* for consistency, SLE and MFR must be monotonic considering also the same historical data as CLE
aqemif_el_ssp_pol(aqe,j_el,t,n,scen_aqlimits,'%aqbaseline%')$(year(t)<=2025) = aqemif_el_ssp_pol(aqe,j_el,t,n,'M','ssp2');
aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,scen_aqlimits,'%aqbaseline%')$(year(t)<=2025) = aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'M','ssp2');

loop((tnofirst(t),tm1)$(pre(tm1,t) and (year(t)>2025)),
      aqemif_el_ssp_pol(aqe,j_el,t,n,scen_aqlimits,'%aqbaseline%') = min(aqemif_el_ssp_pol(aqe,j_el,t,n,scen_aqlimits,'%aqbaseline%'),
                                                                     aqemif_el_ssp_pol(aqe,j_el,tm1,n,scen_aqlimits,'%aqbaseline%'));
      aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,scen_aqlimits,'%aqbaseline%') = min(aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,scen_aqlimits,'%aqbaseline%'),
                                                                                    aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,tm1,n,scen_aqlimits,'%aqbaseline%'));
);    

* * macros to interpolate linearly between target points
* $macro aqemif_el_traj(y0,yf,v0,vf) \
* aqemif_el_ssp(aqe,j_el,t,n,ssp)$((year(t)>=y0) and (year(t)<=yf)) = \
*      v0 + (vf - v0) * (year(t) - y0)/(yf - y0);

* $macro aqemif_fen_traj(y0,yf,v0,vf) \
* aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,ssp)$((year(t)>=y0) and (year(t)<=yf)) = \
*      v0 + (vf - v0) * (year(t) - y0)/(yf - y0);

parameter aqemif_el_ssp(aqe,j_el,t,n,ssp) 'Emission Factors for electricity production for a chosen policy scenario [kt/PJ/yr]';
parameter aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,ssp) 'Emission Factors for final energy for a chosen policy scenario [kt/PJ/yr]';

* All scenarios in the input are the same except for VL, as default we take the others
aqemif_el_ssp(aqe,j_el,t,n,ssp) = aqemif_el_ssp_pol(aqe,j_el,t,n,'M',ssp);
aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,ssp) = aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'M',ssp);

* if((sameas('%aqbaseline%','ssp1') or sameas('%aqbaseline%','ssp5')),
* aqemif_el_traj(2030,2050,aqemif_el_ssp_pol(aqe,j_el,t,n,'CLE','%aqbaseline%'),aqemif_el_ssp_pol(aqe,j_el,t,n,'SLE','%aqbaseline%'));
* aqemif_el_traj(2050,2070,aqemif_el_ssp_pol(aqe,j_el,t,n,'SLE','%aqbaseline%'),aqemif_el_ssp_pol(aqe,j_el,t,n,'MFR','%aqbaseline%'));
* aqemif_el_ssp(aqe,j_el,t,n,'%aqbaseline%')$(year(t)>2070) = aqemif_el_ssp_pol(aqe,j_el,t,n,'MFR','%aqbaseline%');

* aqemif_fen_traj(2030,2050,aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'CLE','%aqbaseline%'),aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'SLE','%aqbaseline%'));
* aqemif_fen_traj(2050,2070,aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'SLE','%aqbaseline%'),aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'MFR','%aqbaseline%'));
* aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,'%aqbaseline%')$(year(t)>2070) = aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'MFR','%aqbaseline%');
* else
* aqemif_el_traj(2030,2100,aqemif_el_ssp_pol(aqe,j_el,t,n,'CLE','%aqbaseline%'),aqemif_el_ssp_pol(aqe,j_el,t,n,'SLE','%aqbaseline%'));
* aqemif_el_ssp(aqe,j_el,t,n,'%aqbaseline%')$(year(t)>2100) = aqemif_el_ssp_pol(aqe,j_el,t,n,'SLE','%aqbaseline%');

* aqemif_fen_traj(2030,2100,aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'CLE','%aqbaseline%'),aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'SLE','%aqbaseline%'));
* aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,'%aqbaseline%')$(year(t)>2100) = aqemif_fen_ssp_pol(aqe,j_nel,z_all,fr,t,n,'SLE','%aqbaseline%');
* );

parameter fen_map(j_nel,z_all,fr) 'Map for sectoral weighting';
fen_map(j_nel,z_all,fr) = yes$(sum((aqe,t,n,ssp), aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,ssp))>0);

parameter cams_world_bunk_regr(aqe,aqsec) 'Regression from CO2 to aq emissions for bunkers [kt/ktCO2]';
$loaddc cams_world_bunk_regr

parameter exo_regr_regional(aqe,aqsec,n) 'Regression coefficient from CH4 to aq emissions for agrars, grabrn and wastes';
$loaddc exo_regr_regional

parameter exo_regr_quantiles(aqe,aqsec,*) 'Regression coefficient quantiles';
$loaddc exo_regr_quantiles

parameter exo_regr_ssp(aqe,aqsec,n,t,ssp) 'Regression coefficient pathway';

$macro exo_regr_traj(y0,yf,v0,vf) \
exo_regr_ssp(aqe,aqsec,n,t,ssp)$((year(t)>=y0) and (year(t)<=yf)) = \
     v0 + (vf - v0) * (year(t) - y0)/(yf - y0);

exo_regr_ssp(aqe,aqsec,n,t,ssp) = exo_regr_regional(aqe,aqsec,n);
if((sameas('%aqbaseline%','ssp1') or sameas('%aqbaseline%','ssp5')),
exo_regr_traj(2030,2070,exo_regr_regional(aqe,aqsec,n),min(exo_regr_regional(aqe,aqsec,n),exo_regr_quantiles(aqe,aqsec,'q50')));
exo_regr_ssp(aqe,aqsec,n,t,ssp)$(year(t)>=2070) = min(exo_regr_regional(aqe,aqsec,n),exo_regr_quantiles(aqe,aqsec,'q50'));
elseif(sameas('%aqbaseline%','ssp2')),
exo_regr_traj(2030,2070,exo_regr_regional(aqe,aqsec,n),min(exo_regr_regional(aqe,aqsec,n),exo_regr_quantiles(aqe,aqsec,'q75')));
exo_regr_ssp(aqe,aqsec,n,t,ssp)$(year(t)>=2070) = min(exo_regr_regional(aqe,aqsec,n),exo_regr_quantiles(aqe,aqsec,'q75'));
);

parameter transp_regr_regional(aqe,n) 'Regression coefficient from CO2 to aq emissions for non-road domestic transport [kt/ktCO2]';
$loaddc transp_regr_regional

parameter non_road_share(n) 'Share of energy for non-road domestic transport over total domestic transport';

parameter exo_extrap_coeff_regional(aqe,aqsec,t,n,ssp) 'Fixed-effect coefficient for extrapolation of solvents';
$loaddc exo_extrap_coeff_regional

parameter data_calib_iso3(aqe,aqsec,t,n) 'Regional emissions from calibration data (CAMS and CEDS) [Mt/yr]';
parameter data_calib_world(aqe,aqsec,t) 'World emissions from calibration data (CAMS and CEDS) [Mt/yr]';

scalar aq_calib_year 'Last year available in calibration data';

$ifthen.ceds set aq_calib_ceds

parameter ceds_calib_iso3(aqe,aqsec,t,n);
$loaddc ceds_calib_iso3

parameter ceds_calib_world(aqe,aqsec,t);
$loaddc ceds_calib_world

data_calib_iso3(aqe,aqsec,t,n) = ceds_calib_iso3(aqe,aqsec,t,n);
data_calib_world(aqe,aqsec,t) = ceds_calib_world(aqe,aqsec,t);

aq_calib_year = 2020;

$else.ceds 

parameter cams_calib_iso3(aqe,aqsec,t,n);
$loaddc cams_calib_iso3

parameter cams_calib_world(aqe,aqsec,t);
$loaddc cams_calib_world

data_calib_iso3(aqe,aqsec,t,n) = cams_calib_iso3(aqe,aqsec,t,n);
data_calib_world(aqe,aqsec,t) = cams_calib_world(aqe,aqsec,t);

aq_calib_year = 2025;

$endif.ceds


$gdxin


parameter q_activity(j,t,n) 'Activity of Energy Sector [TWh/yr]';
parameter aqemiwitch_2005(aqe,n,aqsec) 'WITCH regional emissions in 2005 [Tg/yr]';
parameter aqscale(aqe,n,aqsec,t) 'Calibration scales for regions';
parameter aqscalew(aqe,aqsec,t) 'Calibration scales for the world';
parameter share_fen_norm(j,z_all,t,n) 'Normalized share of non-energy sector per fuel';

scalar twh2pj /3.6/;

*-----------------------------------------------------*
$elseif %phase%=='compute_data'

* Normalize share_fen to the sectors for which emission factors are available
share_fen_norm(j_nel,z,t,n)$(sum((zz,fr), fen_map(j_nel,zz,fr)*share_fen(zz,fr,t,n))>0) = 
      sum(fr, fen_map(j_nel,z,fr)*share_fen(z,fr,t,n))/sum((zz,fr), fen_map(j_nel,zz,fr)*share_fen(zz,fr,t,n));
share_fen_norm('nelcoalccs','industry',t,n) = 1;
share_fen_norm('nelcoalccs',z,t,n)$(not sameas(z, 'industry')) = 0;
share_fen_norm('ldv_oil','road_trans',t,n) = 1;
share_fen_norm('frt_oil','road_trans',t,n) = 1;
share_fen_norm('ldv_biomass','road_trans',t,n) = 1;
share_fen_norm('frt_biomass','road_trans',t,n) = 1;

* ensure that emission factors don't grow above 2025 levels
* aqemif_el_ssp(aqe,j_el,t,n,'%aqbaseline%')$(year(t)>2025) = min(aqemif_el_ssp(aqe,j_el,t,n,'%aqbaseline%'),
*                                                                 aqemif_el_ssp(aqe,j_el,'5',n,'%aqbaseline%'));
* aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,'%aqbaseline%')$(year(t)>2025) = min(aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,'%aqbaseline%'),
*                                                                            aqemif_fen_ssp(aqe,j_nel,z_all,fr,'5',n,'%aqbaseline%'));                                                          

* GDP growth coefficient for solvents
* This is coefficient b1 of the regression performed in make_data_mod_air_quality
scalar solv_nmvocs_gdp_coeff /0.03721254/;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variables
        AQ_EMI(aqe,aqsec,t,n)          'Regional Air Quality emissions [kt/yr]'
        AQ_EMI_J_EL(aqe,j_el,t,n)         'Regional Air Quality emissions in j sectors, electricity [kt/yr]'
        AQ_EMI_J_FEN(aqe,j_nel,z_all,t,n)  'Regional Air Quality emissions in j sectors, final energy [kt/yr]'
        AQ_WEMI(aqe,aqsec,t)           'World Air Quality emissions [kt/yr]'
;

loadvarbnd(AQ_EMI,'(aqe,aqsec,t,n)',0,0,inf);
*AQ_EMI.scale('SO2',aqsec,t,n) = 1e-3;

loadvarbnd(AQ_EMI_J_EL,'(aqe,j_el,t,n)',0,0,inf);

loadvarbnd(AQ_EMI_J_FEN,'(aqe,j_nel,z_all,t,n)',0,0,inf);

loadvarbnd(AQ_WEMI,'(aqe,aqsec,t)',0,0,inf);

$ifthen.apf set solve_airquality

variable Q_ACTIVITY(j,t,n)           'Activity of Energy Sector [TWh/yr]';
loadvarbnd(Q_ACTIVITY,'(j,t,n)',0,0,inf);

Q_ACTIVITY.L('elpc_new',t,n) = Q_IN.L('coal','elpc_new',t,n);
Q_ACTIVITY.L('elpc_old',t,n) = Q_IN.L('coal','elpc_old',t,n);

Q_ACTIVITY.L('elpb_new',t,n) = Q_IN.L('solidbio','elpb_new',t,n);
Q_ACTIVITY.L('elpb_old',t,n) = Q_IN.L('solidbio','elpb_old',t,n);

Q_ACTIVITY.L('elcigcc',t,n) = Q_IN.L('coal','elcigcc',t,n);
Q_ACTIVITY.L('elbigcc',t,n) = Q_IN.L('solidbio','elbigcc',t,n);

Q_ACTIVITY.L('eloil',t,n) = Q_IN.L('oil','eloil_new',t,n) + Q_IN.L('oil','eloil_old',t,n);

Q_ACTIVITY.L('elgastr',t,n) = sum(jfed$(csi('gas',jfed,t,n) and xiny(jfed,jel) and not sameas(jfed,'elgasccs')), Q_IN.L('gas',jfed,t,n));
Q_ACTIVITY.L('elgasccs',t,n) = Q_IN.L('gas','elgasccs',t,n);
#
Q_ACTIVITY.L('nelgas',t,n) =  Q_IN.L('gas','nelgas',t,n);

Q_ACTIVITY.L('nelcoaltr',t,n) = Q_IN.L('coal','nelcoaltr',t,n);
Q_ACTIVITY.L('nelcoalccs',t,n) = Q_IN.L('coal','nelcoalccs',t,n);

Q_ACTIVITY.L('neltrbiofuel',t,n) = Q_IN.L('trbiofuel','neltrbiofuel',t,n);

Q_ACTIVITY.L('neltrbiomass',t,n) = Q_IN.L('trbiomass','neltrbiomass',t,n);

Q_ACTIVITY.L('neloil',t,n) = Q_IN.L('oil','neloil',t,n);
Q_ACTIVITY.L('neloil_out',t,n) = Q_OUT.L('oil',t,n);

Q_ACTIVITY.L('neladvbio',t,n) = Q_IN.L('advbiofuel','neladvbio',t,n);

* light-duty road transport
Q_ACTIVITY.L('ldv_oil',t,n) = sum(ldv_qact('oil',jfed),Q_IN.L('oil',jfed,t,n));
Q_ACTIVITY.L('ldv_biomass',t,n) = sum(ldv_qact(f,jfed)$(sameas(f,'trbiofuel') or sameas(f,'advbiofuel')),Q_IN.L(f,jfed,t,n));

* freight
Q_ACTIVITY.L('frt_oil',t,n) = sum(transp_freight_qact('oil',jfed),Q_IN.L('oil',jfed,t,n));
Q_ACTIVITY.L('frt_biomass',t,n) = sum(transp_freight_qact(f,jfed)$(sameas(f,'trbiofuel') or sameas(f,'advbiofuel')),Q_IN.L(f,jfed,t,n));

$endif.apf

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(AQ_EMI,'(aqe,aqsec,t,n)')
tfixvar(AQ_EMI_J_EL,'(aqe,j_el,t,n)')
tfixvar(AQ_EMI_J_FEN,'(aqe,j_nel,z_all,t,n)')
tfixvar(AQ_WEMI,'(aqe,aqsec,t)')

$ifthen.apf set solve_airquality

tfixvar(Q_ACTIVITY,'(j,t,n)')

$endif.apf

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

$ifthen.apf set solve_airquality

eqq_activity_elpcn_%clt%
eqq_activity_elpco_%clt%

eqq_activity_elpbn_%clt%
eqq_activity_elpbo_%clt%

eqq_activity_elcigcc_%clt%
eqq_activity_elbigcc_%clt%

eqq_activity_eloil_%clt%

eqq_activity_elgastr_%clt%
eqq_activity_elgasccs_%clt%

eqq_activity_nelgas_%clt%

eqq_activity_nelcoaltr_%clt%
eqq_activity_nelcoalccs_%clt%

eqq_activity_neltrbiofuel_%clt%

eqq_activity_neltrbiomass_%clt%

eqq_activity_neloil_%clt%
eqq_activity_neloilout_%clt%

eqq_activity_advbio_%clt%

eqq_activity_ldvoil_%clt%
eqq_activity_ldvbiomass_%clt%

eqq_activity_frtoil_%clt%
eqq_activity_frtbiomass_%clt%

eq_aq_emi_j_el_%clt%
eq_aq_emi_j_fen_%clt%
eq_aq_emi_%clt%

$endif.apf

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'


$ifthen.apf set solve_airquality

eqq_activity_elpcn_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elpc_new',t,n) =e= Q_IN('coal','elpc_new',t,n);
eqq_activity_elpco_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elpc_old',t,n) =e= Q_IN('coal','elpc_old',t,n);

eqq_activity_elpbn_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elpb_new',t,n) =e= Q_IN('solidbio','elpb_new',t,n);
eqq_activity_elpbo_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elpb_old',t,n) =e= Q_IN('solidbio','elpb_old',t,n);


eqq_activity_elcigcc_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elcigcc',t,n) =e= Q_IN('coal','elcigcc',t,n);
eqq_activity_elbigcc_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elbigcc',t,n) =e= Q_IN('solidbio','elbigcc',t,n);

eqq_activity_eloil_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('eloil',t,n) =e= Q_IN('oil','eloil_new',t,n) + Q_IN('oil','eloil_old',t,n);

eqq_activity_elgastr_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elgastr',t,n) =e= sum(jfed$(csi('gas',jfed,t,n) and xiny(jfed,jel) and not sameas(jfed,'elgasccs')), Q_IN('gas',jfed,t,n));

eqq_activity_elgasccs_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('elgasccs',t,n) =e= Q_IN('gas','elgasccs',t,n);

eqq_activity_nelgas_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('nelgas',t,n) =e= Q_IN('gas','nelgas',t,n);

eqq_activity_nelcoaltr_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('nelcoaltr',t,n) =e= Q_IN('coal','nelcoaltr',t,n);
eqq_activity_nelcoalccs_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('nelcoalccs',t,n) =e= Q_IN('coal','nelcoalccs',t,n);

eqq_activity_neltrbiofuel_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('neltrbiofuel',t,n) =e= Q_IN('trbiofuel','neltrbiofuel',t,n);

eqq_activity_neltrbiomass_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('neltrbiomass',t,n) =e= Q_IN('trbiomass','neltrbiomass',t,n);

eqq_activity_neloil_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('neloil',t,n) =e= Q_IN('oil','neloil',t,n);
eqq_activity_neloilout_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('neloil_out',t,n) =e= Q_OUT('oil',t,n);

eqq_activity_advbio_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('neladvbio',t,n) =e= Q_IN('advbiofuel','neladvbio',t,n);

eqq_activity_ldvoil_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('ldv_oil',t,n) =e= sum(ldv_qact('oil',jfed), Q_IN('oil',jfed,t,n));
eqq_activity_ldvbiomass_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('ldv_biomass',t,n) =e= sum(ldv_qact(f,jfed)$(sameas(f,'trbiofuel') or sameas(f,'advbiofuel')),Q_IN(f,jfed,t,n));
eqq_activity_frtoil_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('frt_oil',t,n) =e= sum(frt_qact('oil',jfed),Q_IN('oil',jfed,t,n));
eqq_activity_frtbiomass_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_ACTIVITY('frt_biomass',t,n) =e= sum(frt_qact(f,jfed)$(sameas(f,'trbiofuel') or sameas(f,'advbiofuel')),Q_IN(f,jfed,t,n));

* AQ emissions  in j sectors
eq_aq_emi_j_el_%clt%(aqe,j_el,t,n)$(mapn_th('%clt%'))..
    AQ_EMI_J_EL(aqe,j_el,t,n) =e= aqemif_el_ssp(aqe,j_el,t,n,'%aqbaseline%') *
$if set ap_feedback                                        (1-ABAT_AP(aqe,j_el,t,n)) *
                                                           Q_ACTIVITY(j_el,t,n) * twh2pj ;

eq_aq_emi_j_fen_%clt%(aqe,j_nel,z_all,t,n)$(mapn_th('%clt%'))..
    AQ_EMI_J_FEN(aqe,j_nel,z_all,t,n) =e= sum(fr, aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,'%aqbaseline%')) *
                                                           share_fen_norm(j_nel,z_all,t,n) *
$if set ap_feedback                                        (1-ABAT_AP(aqe,j_nel,t,n)) *
                                                           Q_ACTIVITY(j_nel,t,n) * twh2pj ;

* AQ emissions [energy related]
eq_aq_emi_%clt%(aqe,'nrgced',t,n)$(mapn_th('%clt%') and (not exo_aqsec(aqsec)))..
     AQ_EMI.L(aqe,'nrgced',t,n)$(not tfix(t)) = sum(j_el, AQ_EMI_J_EL.L(aqe,j_el,t,n));
eq_aq_emi_%clt%(aqe,aqsec,t,n)$(mapn_th('%clt%') and (not exo_aqsec(aqsec) and not sameas(aqsec, 'nrgced')))..
     AQ_EMI.L(aqe,aqsec,t,n)$((not tfix(t)) 
                              and not exo_aqsec(aqsec) 
                              and not sameas(aqsec,'nrgced')) = 
                              sum((j_nel,z_all), map_z_aqsec(z_all,aqsec)*AQ_EMI_J_FEN.L(aqe,j_nel,z_all,t,n));


$endif.apf

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

$ifthen.apf not set solve_airquality
* AQ emissions [non-energy related]

q_activity('elpc_new',t,n) = Q_IN.L('coal','elpc_new',t,n);
q_activity('elpc_old',t,n) = Q_IN.L('coal','elpc_old',t,n);

q_activity('elpb_new',t,n) = Q_IN.L('solidbio','elpb_new',t,n);
q_activity('elpb_old',t,n) = Q_IN.L('solidbio','elpb_old',t,n);

q_activity('elcigcc',t,n) = Q_IN.L('coal','elcigcc',t,n);
q_activity('elpc_ccs',t,n) = Q_IN.L('coal','elpc_ccs',t,n);
q_activity('elpc_oxy',t,n) = Q_IN.L('coal','elpc_oxy',t,n);
q_activity('elbigcc',t,n) = Q_IN.L('solidbio','elbigcc',t,n);

q_activity('eloil',t,n) = Q_IN.L('oil','eloil_new',t,n) + Q_IN.L('oil','eloil_old',t,n);

q_activity('elgastr',t,n) = sum(jfed$(csi('gas',jfed,t,n) and xiny(jfed,jel) and not sameas(jfed,'elgasccs')), Q_IN.L('gas',jfed,t,n));
q_activity('elgasccs',t,n) = Q_IN.L('gas','elgasccs',t,n);
#
q_activity('nelgas',t,n) =  Q_IN.L('gas','nelgas',t,n);

q_activity('nelcoaltr',t,n) = Q_IN.L('coal','nelcoaltr',t,n);
q_activity('nelcoalccs',t,n) = Q_IN.L('coal','nelcoalccs',t,n);

q_activity('neltrbiofuel',t,n) = Q_IN.L('trbiofuel','neltrbiofuel',t,n);

q_activity('neltrbiomass',t,n) = Q_IN.L('trbiomass','neltrbiomass',t,n);

q_activity('neloil',t,n) = Q_IN.L('oil','neloil',t,n);
q_activity('neloil_out',t,n) = Q_OUT.L('oil',t,n);

q_activity('neladvbio',t,n) = Q_IN.L('advbiofuel','neladvbio',t,n);

q_activity('ldv_oil',t,n)  = sum(jfed$ldv_qact('oil',jfed), Q_IN.L('oil',jfed,t,n));
q_activity('ldv_biomass',t,n) = sum((fuel,jfed)$(ldv_qact(fuel,jfed) and (sameas(fuel,'trbiofuel') or sameas(fuel,'advbiofuel'))), Q_IN.L(fuel,jfed,t,n));

*freight
q_activity('frt_oil',t ,n)  = sum(jfed$frt_qact('oil',jfed), Q_IN.L('oil',jfed,t,n));
q_activity('frt_biomass',t,n) = sum((fuel,jfed)$(frt_qact(fuel,jfed) and (sameas(fuel,'trbiofuel') or sameas(fuel,'advbiofuel'))), Q_IN.L(fuel,jfed,t,n));

* AQ emissions  in j sectors
AQ_EMI_J_EL.L(aqe,j_el,t,n)$((not tfix(t))) =
                                        aqemif_el_ssp(aqe,j_el,t,n,'%aqbaseline%') *
$if set ap_feedback                     (1-ABAT_AP.L(aqe,j_el,t,n)) *
                                        q_activity(j_el,t,n) * twh2pj ;

AQ_EMI_J_FEN.L(aqe,j_nel,z_all,t,n)$(not tfix(t)) =
                                        sum(fr, aqemif_fen_ssp(aqe,j_nel,z_all,fr,t,n,'%aqbaseline%')) *
                                        share_fen_norm(j_nel,z_all,t,n) *
$if set ap_feedback                     (1-ABAT_AP.L(aqe,j_nel,t,n)) *
                                        q_activity(j_nel,t,n) * twh2pj ;

#
* AQ emissions [energy related]
AQ_EMI.L(aqe,'nrgced',t,n)$(not tfix(t)) = sum(j_el, AQ_EMI_J_EL.L(aqe,j_el,t,n));
AQ_EMI.L(aqe,aqsec,t,n)$((not tfix(t)) 
                         and not exo_aqsec(aqsec) 
                         and not sameas(aqsec,'nrgced')) = 
                         sum((j_nel,z_all), map_z_aqsec(z_all,aqsec)*AQ_EMI_J_FEN.L(aqe,j_nel,z_all,t,n));


$endif.apf

* Regional regressions for agrars, agrwbf, grabrn (connected to globiom) and wastes (connected to mac)
* Q_EMI is measured in Gt Ceq and not in kt CH4, so we need to convert with factor 1e6 * c2co2 / emi_gwp('ch4')
AQ_EMI.L(aqe,'agrars',t,n)$(not tfix(t)) = exo_regr_ssp(aqe,'agrars',n,t,'%aqbaseline%') * 1e6 * c2co2 / emi_gwp('ch4') * 
                                             (Q_EMI.L('ch4_agr_rice',t,n) + Q_EMI.L('ch4_agr_manu',t,n) + Q_EMI.L('ch4_agr_entf',t,n));
AQ_EMI.L(aqe,'agrwbf',t,n)$(not tfix(t)) = exo_regr_ssp(aqe,'agrwbf',n,t,'%aqbaseline%') * 1e6 * c2co2 / emi_gwp('ch4') * Q_EMI.L('ch4_bio',t,n);
AQ_EMI.L(aqe,'grabrn',t,n)$(not tfix(t)) = exo_regr_ssp(aqe,'grabrn',n,t,'%aqbaseline%') * 1e6 * c2co2 / emi_gwp('ch4') * Q_EMI.L('ch4_lnd_gbrn',t,n);
*AQ_EMI.L(aqe,'grabrn',t,n)$(not tfix(t) and year(t) eq 2005 and not AQ_EMI.L(aqe,'grabrn',t,n)) = valuein(2010,AQ_EMI.L(aqe,'grabrn',tt,n)); # Fix with new globiom LUT
AQ_EMI.L(aqe,'wastes',t,n)$(not tfix(t)) = exo_regr_ssp(aqe,'wastes',n,t,'%aqbaseline%') * 1e6 * c2co2 / emi_gwp('ch4') * Q_EMI.L('ch4_wst',t,n);

* Regional regressions for non-road domestic transpor
* Take the latest q_fen_other_transport (it's validation data)
non_road_share(n) = sum(fr, q_fen_other_transp('transport',fr,'4',n))/sum(fr,
    q_fen_other_transp('transport',fr,'4',n) + q_fen_other_transp('road_trans',fr,'4',n));
AQ_EMI.L(aqe,'domtra',t,n)$(not tfix(t)) = AQ_EMI.L(aqe,'domtra',t,n) + (
     non_road_share(n) * Q_EMI_FEN.L('transport',t,n) * 1e6 * c2co2 * transp_regr_regional(aqe,n));

* Extrapolated values for solvents
* Factor 1000 for conversion from Mt to kt
* AQ_EMI.L(aqe,'solven',t,n)$(not tfix(t)) = exo_extrap_regional(aqe,'solven',t,n,'%aqbaseline%') * 1000;
AQ_EMI.L('VOC','solven',tfirst,n) = data_calib_iso3('VOC','solven',tfirst,n)*1000;
loop((tnofirst(t),tm1)$(pre(tm1,t) and not tfix(t)),
     AQ_EMI.L('VOC','solven',t,n) = AQ_EMI.L('VOC','solven',tm1,n) * 
                                      exo_extrap_coeff_regional('VOC','solven',tm1,n,'%aqbaseline%') * 
                                      ((Q.L('y',t,n)/l(t,n))/
                                       (Q.L('y',tm1,n)/l(tm1,n)))**solv_nmvocs_gdp_coeff * 
                                      l(t,n)/l(tm1,n);
);

* Fixed value at last ceds data point for forest burning
AQ_EMI.L(aqe,'fstbrn',t,n)$(year(t) le 2015) = data_calib_iso3(aqe,'fstbrn',t,n) * 1000;
AQ_EMI.L(aqe,'fstbrn',t,n)$(year(t) > 2015) = AQ_EMI.L(aqe,'fstbrn','3',n);

* Regressions for trasea and traair, for the moment only for world values
* Bunkers only take into account international transport
* The difference wrt total (international+domestic) is fixed by calibration
* This is valid undre the assumption that the ratio of international to domestic transport will remain constant in time
* Factor 1e6 * c2co2 to go from Mt Ceq (Q_EMI) to kt (cams_world_bunk_regr)
AQ_WEMI.L(aqe,'trasea',t)$(not tfix(t)) = 1e6 * c2co2 * cams_world_bunk_regr(aqe,'trasea') * sum(n, Q_EMI.L('co2_bunk_sea',t,n));
AQ_WEMI.L(aqe,'traair',t)$(not tfix(t)) = 1e6 * c2co2 * cams_world_bunk_regr(aqe,'traair') * sum(n, Q_EMI.L('co2_bunk_air',t,n));

aqemiwitch_2005(aqe,n,aqsec) = AQ_EMI.L(aqe,aqsec,tfirst,n);

* Check if aqscale is already calibrated 
aqscale(aqe,n,aqsec,t) = 1;
if( sum((aqe,n)$(aqemiwitch_2005(aqe,n,'nrgced') gt 0),
     data_calib_iso3(aqe,'nrgced',tfirst,n) * 1000) eq sum((aqe,n)$(aqemiwitch_2005(aqe,n,'nrgced') gt 0),
     aqemiwitch_2005(aqe,n,'nrgced')),
* If it is, load it
    loadpar(aqscale,'(aqe,n,aqsec,t)',na);
    loadpar(aqscalew,'(aqe,aqsec,t)',na);

* If scales have been loaded and there is a tfix, they need not be applied to solvents
* This is because the extrapolation starting point would have already been scaled in a previous run
    if( (tfix('1')),
        AQ_EMI.L(aqe,aqsec,t,n)$((not tfix(t)) and (not sameas(aqsec,'solven'))) = AQ_EMI.L(aqe,aqsec,t,n) * aqscale(aqe,n,aqsec,t);
    else 
        AQ_EMI.L(aqe,aqsec,t,n)$(not tfix(t)) = AQ_EMI.L(aqe,aqsec,t,n) * aqscale(aqe,n,aqsec,t);
    )

else
* Otherwise, calibrate with CAMS/CEDS data
* air transport available until 2023 -> use 2020
* grabrn, fstbrn from ceds available until 2015
* all other sectors available until 2025 for CAMS, 2020 for CEDS
* factor 1000 accounts for the conversion from Mt (data_calib) to kt (AQ_EMI)
* the average of historical years is taken for the future

     aqscale(aqe,n,aqsec,t)$((sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn')) and (year(t) le 2015)
                              and (AQ_EMI.L(aqe,aqsec,t,n) gt 0)) = data_calib_iso3(aqe,aqsec,t,n)*1e3 / AQ_EMI.L(aqe,aqsec,t,n);
     aqscalew(aqe,aqsec,t)$((sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn')) and (year(t) le 2015)
                              and (sum(n, AQ_EMI.L(aqe,aqsec,t,n)) gt 0)) = sum(n,data_calib_iso3(aqe,aqsec,t,n))*1e3/
                                                                            sum(n,AQ_EMI.L(aqe,aqsec,t,n));
     aqscale(aqe,n,aqsec,t)$((sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn')) and (year(t) > 2015)
                              and (sum(tt$(year(tt) le 2015), AQ_EMI.L(aqe,aqsec,tt,n))>0)) = 
                              sum(tt$(year(tt) le 2015), data_calib_iso3(aqe,aqsec,tt,n)*1e3)/sum(tt$(year(tt) le 2015), AQ_EMI.L(aqe,aqsec,tt,n));
     aqscalew(aqe,aqsec,t)$((sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn')) and (year(t) > 2015)
                              and (sum((n,tt)$(year(tt) le 2015), AQ_EMI.L(aqe,aqsec,tt,n))>0)) = 
                              sum((n,tt)$(year(tt) le 2015), data_calib_iso3(aqe,aqsec,tt,n)*1e3)/
                              sum((n,tt)$(year(tt) le 2015), AQ_EMI.L(aqe,aqsec,tt,n));
                                                       
* all other sectors are calibrated with the latest available data
     aqscale(aqe,n,aqsec,t)$(not(sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn') or sameas(aqsec,'traair') or sameas(aqsec,'trasea')) and year(t) le aq_calib_year
                              and (AQ_EMI.L(aqe,aqsec,t,n) gt 0)) = data_calib_iso3(aqe,aqsec,t,n)*1e3/AQ_EMI.L(aqe,aqsec,t,n);
     aqscalew(aqe,aqsec,t)$(not(sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn') or sameas(aqsec,'traair') or sameas(aqsec,'trasea')) and year(t) le aq_calib_year
                              and (sum(n,AQ_EMI.L(aqe,aqsec,t,n)) gt 0)) = sum(n,data_calib_iso3(aqe,aqsec,t,n))*1e3/
                                                                           sum(n,AQ_EMI.L(aqe,aqsec,t,n));
     aqscale(aqe,n,aqsec,t)$(not(sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn') or sameas(aqsec,'traair') or sameas(aqsec,'trasea')) and year(t) gt aq_calib_year
                              and (sum(tt$(year(tt) le aq_calib_year), AQ_EMI.L(aqe,aqsec,tt,n))>0)) =
                              sum(tt$(year(tt) le aq_calib_year), data_calib_iso3(aqe,aqsec,tt,n)*1e3)/sum(tt$(year(tt) le aq_calib_year), AQ_EMI.L(aqe,aqsec,tt,n));
     aqscalew(aqe,aqsec,t)$(not(sameas(aqsec,'grabrn') or sameas(aqsec,'fstbrn') or sameas(aqsec,'traair') or sameas(aqsec,'trasea')) and year(t) gt aq_calib_year
                              and (sum((n,tt)$(year(tt) le aq_calib_year), AQ_EMI.L(aqe,aqsec,tt,n))>0)) =
                              sum((n,tt)$(year(tt) le aq_calib_year), data_calib_iso3(aqe,aqsec,tt,n)*1e3)/
                              sum((n,tt)$(year(tt) le aq_calib_year), AQ_EMI.L(aqe,aqsec,tt,n));


* Scale limits
* The rationale behind this scaling is to make outliers converge to the mean calibration scale
     aqscale(aqe,n,aqsec,t)$(year(t) eq 2025) = max(0,min(10*aqscalew(aqe,aqsec,t), aqscale(aqe,n,aqsec,t)));
     aqscale(aqe,n,aqsec,t)$(year(t) eq 2030) = max(0,min(5*aqscalew(aqe,aqsec,t), aqscale(aqe,n,aqsec,t)));
     aqscale(aqe,n,aqsec,t)$(year(t) eq 2035) = max(0,min(3*aqscalew(aqe,aqsec,t), aqscale(aqe,n,aqsec,t)));
     aqscale(aqe,n,aqsec,t)$(year(t) ge 2040) = aqscale(aqe,n,aqsec,'7');


* Sea transport calibration data is up to the last calib year, air transport up to 2020
* Because of new regulations on shipping emissions since 2020, for trasea we take the latest
     aqscalew(aqe,'trasea',t)$(year(t) le aq_calib_year) = (data_calib_world(aqe,'trasea',t) + sum(n, data_calib_iso3(aqe,'trasea',t,n))) * 1e3 / AQ_WEMI.L(aqe,'trasea',t);
     aqscalew(aqe,'trasea',t)$(year(t) > aq_calib_year and valuein(aq_calib_year,AQ_WEMI.l(aqe,'trasea',tt)) gt 0) = 
                                             valuein(aq_calib_year, (data_calib_world(aqe,'trasea',tt) + sum(n, data_calib_iso3(aqe,'trasea',tt,n))) * 1e3 / AQ_WEMI.l(aqe,'trasea',tt));

     aqscalew(aqe,'traair',t)$(year(t) le 2020) = (data_calib_world(aqe,'traair',t) + sum(n, data_calib_iso3(aqe,'traair',t,n)))*1000/AQ_WEMI.L(aqe,'traair',t);
     aqscalew(aqe,'traair',t)$(year(t) > 2020 and (sum(tt$(year(tt) le 2020), AQ_WEMI.L(aqe,'traair',tt))>0)) = 
                                             sum(tt$(year(tt) le 2020), (data_calib_world(aqe,'traair',tt) + sum(n, data_calib_iso3(aqe,'traair',tt,n)))*1000)/
                                             sum(tt$(year(tt) le 2020), AQ_WEMI.L(aqe,'traair',tt));

     AQ_EMI.L(aqe,aqsec,t,n)$(not tfix(t)) = AQ_EMI.L(aqe,aqsec,t,n) * aqscale(aqe,n,aqsec,t);

);




AQ_WEMI.L(aqe,aqsec,t)$(not tfix(t) and (not sameas(aqsec,'trasea')) and (not sameas(aqsec,'traair'))) = sum(n, AQ_EMI.L(aqe,aqsec,t,n));
AQ_WEMI.L(aqe,'trasea',t)$(not tfix(t)) = AQ_WEMI.L(aqe,'trasea',t) * aqscalew(aqe,'trasea',t);
AQ_WEMI.L(aqe,'traair',t)$(not tfix(t)) = AQ_WEMI.L(aqe,'traair',t) * aqscalew(aqe,'traair',t);

*-------------------------------------------------------------------------------
$elseif %phase%=='after_solve'

* Compute global AQ emissions
AQ_WEMI.L(aqe,aqsec,t)$(not tfix(t) and (not sameas(aqsec,'trasea')) and (not sameas(aqsec,'traair'))) = sum(n, AQ_EMI.L(aqe,aqsec,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
aqe
aqsec
exo_aqsec
map_z_aqsec
scen_aqlimits
ssp
ldv_qact
frt_qact

* Parameters
aqemif_el_ssp
aqemif_fen_ssp
exo_regr_ssp
aqscale
aqscalew
q_activity
twh2pj

* Variables
AQ_EMI
AQ_EMI_J_EL
AQ_EMI_J_FEN
AQ_WEMI

$endif
