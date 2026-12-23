*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_slr.gms
* Sea-Level Rise
* - Based on Li et al. (2020)
* - Disabled by default, Enable with --solve_slr=1
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set w 'sea level rise components' /
thermo 'Thermal expansion'
gris   'Greenland ice sheet melt'
antis  'Antartic ice sheet melt'
mg     'Mountain glaciers and ice cap melting'
/;

set m /
ml
tc
dp
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

# Parameters
scalar slr_beta /1.33/;
scalar slr_d_ml /50/; #m
scalar slr_d_tc /500/; #m
scalar slr_d_dp /3150/; #m
scalar slr_w_e /0.5e-6/; #ms-1
scalar slr_w_d /0.2e-6/; #ms-1
scalar slr_gamma_ml /2.4e-4/; # K-1
scalar slr_gamma_tc /2.0e-4/; # K-1
scalar slr_gamma_dp /2.1e-4/; # K-1
scalar nbsecyear /31556952/; #s

scalar slr_gris0 /0.0055/; # cm
scalar slr_antis0 /0.009/; #cm
scalar slr_mg0 /0.026/; #cm

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable GMSLR(t,n) 'Global mean sea level rise [m]';
loadvarbnd(GMSLR,'(t,n)',0,0,3)

variable SLR(w,t,n) 'Sea level rise [m]';
loadvarbnd(SLR,'(w,t,n)',1e-6,1e-6,3);
SLR.up('mg',t,n) = 0.4; # Maximum Sea-level rive from mountain glaciers and ice cap melting

TEMP.fx('dp',t,n)$(ORD(t) le 2) = 0;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

$ifthen.x set solve_slr
eqslr_tot_%clt%
eqslr_gris_%clt%
eqslr_antis_%clt%
eqslr_mg_%clt%
eqslr_thermo_%clt%
eqtemp_ml_%clt%
eqtemp_tc_%clt%
eqtemp_dp_%clt%
$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

$ifthen.x set solve_slr
* Global Mean Sea level rise
eqslr_tot_%clt%(t,n)$(mapn_th('%clt%'))..
    GMSLR(t,n) =e= sum(w, SLR(w,t,n));

* Global Mean Sea level rise from Greenland ice sheet melt
eqslr_gris_%clt%(t,n)$(mapn_th('%clt%'))..
    SLR('gris',t,n) =e= sum(tt$(year(tt) < year(t)), 5 * (71.5 * TEMP('atm',tt,n) + 20.4 * TEMP('atm',tt,n)**2 + 2.8 * TEMP('atm',tt,n)**3)) / 3.61e5 + slr_gris0;

* Global Mean Sea level rise from Antartic ice sheet melt
eqslr_antis_%clt%(t,n)$(mapn_th('%clt%'))..
    SLR('antis',t,n) =e= sum(tt$(year(tt) < year(t)), 5 * (0.00074 + 0.00022 * TEMP('atm',tt,n))) + slr_antis0;

* Global Mean Sea level rise from mountain glaciers and ice cap melting
eqslr_mg_%clt%(t,n)$(mapn_th('%clt%'))..
    SLR('mg',t,n) =e= sum(tt$(year(tt) < year(t)), 5 * (0.0008 * TEMP('atm',tt,n)) * (1 - SLR('mg',tt,n) / 0.41)**1.646) + slr_mg0;

* Temperature at different location
eqtemp_ml_%clt%(t,n)$(mapn_th('%clt%'))..
    TEMP('ml',t,n) =e= TEMP('atm',t,n) / slr_beta;

eqtemp_tc_%clt%(t,tp1,n)$(mapn_th1('%clt%'))..
    TEMP('tc',tp1,n) =e= TEMP('tc',t,n) + (slr_w_e / slr_d_tc * (TEMP('ml',t,n) - TEMP('tc',t,n)) -
                                           slr_w_d / slr_d_tc * (TEMP('tc',t,n) - TEMP('dp',t,n))) * nbsecyear * tlen(t);

eqtemp_dp_%clt%(t,tp1,n)$(mapn_th1('%clt%'))..
    TEMP('dp',tp1,n) =e= TEMP('dp',t,n) + (slr_w_d / slr_d_dp * (TEMP('tc',t,n) - TEMP('dp',t,n))) * nbsecyear * tlen(t);

* Global Mean Sea level rise from Thermal expansion
eqslr_thermo_%clt%(t,n)$(mapn_th('%clt%'))..
    SLR('thermo',t,n) =e= slr_gamma_ml * TEMP('ml',t,n) * slr_d_ml +
                          slr_gamma_tc * TEMP('tc',t,n) * slr_d_tc +
                          slr_gamma_dp * TEMP('dp',t,n) * slr_d_dp;

$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* If climate is not solved, ensure atmospheric temperature is fixed
$ifthen.f not set solve_climate

TEMP.fx('atm',t,n) = TEMP.l('atm',t,n);

$endif.f 

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(GMSLR,'(t,n)')
tfixvar(SLR,'(w,t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

GMSLR
SLR

$endif
