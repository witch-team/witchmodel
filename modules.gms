*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules.gms
* Call modules in order
*-------------------------------------------------------------------------------

$set phase %1
$set clt %2
$set mp 'modules'

* Algorithm
$batinclude '%mp%/core_algorithm'

* Time
$batinclude '%mp%/core_time'

* Regions + Coalitions
$batinclude '%mp%/core_regions'
$batinclude '%mp%/cooperation_%cooperation%'

* Core
$batinclude '%mp%/core_welfare'
$batinclude '%mp%/core_economy'
$batinclude '%mp%/core_energy'
$batinclude '%mp%/core_emissions'
$batinclude '%mp%/core_knowledge'
$batinclude '%mp%/core_policy'
$batinclude '%mp%/pol_emi_trading'
$batinclude '%mp%/pol_runs'
$batinclude '%mp%/mod_report'

* Technologies and Emissions
$batinclude '%mp%/mod_energy_efficiency'
$batinclude '%mp%/mod_hydropower'
$batinclude '%mp%/mod_systint'
$batinclude '%mp%/mod_curtailment'
$batinclude '%mp%/mod_nuclear'
$batinclude '%mp%/mod_ghg'
$batinclude '%mp%/mod_fgases'
$batinclude '%mp%/mod_mac_epa'
$batinclude '%mp%/mod_mac_harmsen'
$batinclude '%mp%/mod_landuse'
$batinclude '%mp%/mod_solidbio'
$batinclude '%mp%/mod_elbio'
$batinclude '%mp%/mod_trbiofuel'
$batinclude '%mp%/mod_advbiofuel'
$batinclude '%mp%/mod_ccs'

$batinclude '%mp%/mod_nelcoal'
$if set dynamic_calibration $batinclude '%mp%/calib_wind'
$batinclude '%mp%/mod_wind'
$if set dynamic_calibration $batinclude '%mp%/calib_solar'
$batinclude '%mp%/mod_solar'
$batinclude '%mp%/pol_techno_ssp'


* Energy Carriers
$batinclude '%mp%/mod_oil'
$batinclude '%mp%/mod_uranium'
$batinclude '%mp%/mod_gas'
$batinclude '%mp%/mod_coal'
$batinclude '%mp%/mod_hydrogen'
$batinclude '%mp%/mod_dac'
$batinclude '%mp%/mod_rhc'

* Climate and Impact
$batinclude '%mp%/mod_climate'
$batinclude '%mp%/mod_slr'
$batinclude '%mp%/mod_climate_regional'
$batinclude '%mp%/mod_damage'

* Transport
$batinclude '%mp%/mod_transport_ldv'
$batinclude '%mp%/mod_transport_freight'
$batinclude '%mp%/mod_bunkers'
$batinclude '%mp%/mod_bunkers_aviation'
$batinclude '%mp%/mod_bunkers_maritime'

* Enhanced Weathering
$batinclude '%mp%/mod_ew'

* Socio-economic indicators
$batinclude '%mp%/mod_socecon'

* Linked modules
$batinclude '%mp%/mod_peat'
$batinclude '%mp%/ext_globiom2025'
$batinclude '%mp%/mod_trbiomass'
$batinclude '%mp%/mod_final_energy'

* Optional modules
$if set mod_airquality $batinclude '%mp%/mod_airquality'
$if set mod_water $batinclude '%mp%/mod_water'

* ScenarioMIP policy module
$if %policy%=="scenmip" $batinclude '%mp%/pol_scenmip'

* Current policies
$if set pol_current $batinclude '%mp%/pol_current'

* Calibration
$if set static_calibration $batinclude '%mp%/calib_static'
$batinclude '%mp%/calib_static_fixvars'

* Dynamic Calibration
$ifthen.dyn set dynamic_calibration
$batinclude '%mp%/calib_dyn_tfpy'
$batinclude '%mp%/calib_dyn_tfpn'
$batinclude '%mp%/calib_dyn_elast'
$endif.dyn
