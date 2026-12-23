*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_static_fixvars.gms
* Static Calibration Variable Fixing
*-------------------------------------------------------------------------------

* This module handles fixing calibrated variables for static calibration:
* 1. Extends calibration year values into future periods for key parameters
* 2. Fixes energy and capital variables to historical values in calibration years
*
* Key variables fixed:
* - Technology parameters (mu0, oem0, csi0)
* - Cost parameters (mcost_inv0, p_mkup0) 
* - Capital stock (K)
* - Non-electric energy use (Q_EN for gas and coal)
*-------------------------------------------------------------------------------

$ifthen %phase%=='include_data'

mu0(jel,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mu0(jel,tt,n));
oem0(jreal,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, oem0(jreal,tt,n));
csi0(fuel,jfed,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, csi0(fuel,jfed,tt,n));
mcost_inv0(j,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0(j,tt,n));
p_mkup0(fuel,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, p_mkup0(fuel,tt,n));

$elseif %phase%=='before_solve'

K.fx('fg',tcalib,n) = q0('k',tcalib,n);

* Non-electric energy use
* Q_EN.fx('neloil',tcalib,n) = q0('neloil',tcalib,n);
Q_EN.fx('nelgas',tcalib,n) = q0('nelgas',tcalib,n);
Q_EN.fx('nelcoal',tcalib,n) = q0('nelcoal',tcalib,n);
* Q_EN.fx('neltrbiofuel',tcalib,n) = q0('neltrbiofuel',tcalib,n);
$endif