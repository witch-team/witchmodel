*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_hydropower.gms
* Hydro Power
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

$setglobal hydro_mul1 0.05
$setglobal hydro_mul2 0.05
$if %baseline%=='ssp3' $setglobal hydro_mul2 0.01
$if %baseline%=='ssp4' $setglobal hydro_mul2 0.01

*-------------------------------------------------------------------------------
$elseif  %phase%=='sets'

set j /
    elhydro       'Power plant | Hydro | All'
    elhydro_new   'Power plant | Hydro | New'
    elhydro_old   'Power plant | Hydro | Old'
/;
set jreal(j) / elhydro_new, elhydro_old /;
set jel(jreal) / elhydro_new, elhydro_old /;
set jold(jel) / elhydro_old /;
set jinv(jreal) / elhydro_new /;
set jel_ren(jel) /elhydro_old, elhydro_new/;
set jmcost_inv(jreal) /elhydro_old, elhydro_new/;
set map_j(j,jj) /
    el.elhydro
    elhydro.(elhydro_new, elhydro_old)
/;
set ices_el(iq) /ces_elhydro/;
set map_ices_el(ices_el,j)/
ces_elhydro.elhydro
/;
set jcalib /elhydro/;

set map_calib(jcalib,jreal) /
elhydro.(elhydro_new,elhydro_old)
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_hydropower'
parameter k_en_hydro(n) 'Factor for exogenous investment profiles';
$loaddc k_en_hydro
$gdxin

$gdxin '%datapath%data_validation'
parameter mcost_inv_valid_hydro(*,t,n);
$loaddc mcost_inv_valid_hydro=mcost_inv_valid_irena_hydro
$gdxin

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

mcost_inv0('elhydro_old',tcalib,n) = mcost_inv_valid_hydro('elhydro',tcalib,n);
mcost_inv0('elhydro_old',tcalib,n)$(not mcost_inv0('elhydro_old',tcalib,n)) = valuein(2010, mcost_inv0('elhydro_old',tt,n));
mcost_inv0('elhydro_old',t,n)$(not tcalib(t)) = valuein(%last_year_calib%, mcost_inv0('elhydro_old',tt,n));

mcost_inv0('elhydro_new',tcalib,n) = mcost_inv_valid_hydro('elhydro',tcalib,n);
mcost_inv0('elhydro_new',tcalib,n)$(not mcost_inv0('elhydro_new',tcalib,n)) = valuein(2010, mcost_inv0('elhydro_new',tt,n));
mcost_inv0('elhydro_new',t,n)$(not tcalib(t)) = valuein(%last_year_calib%, mcost_inv0('elhydro_new',tt,n));

MCOST_INV.fx('elhydro_new',t,n)$(not tfix(t) and year(t) le 2020) = mcost_inv_valid_hydro('elhydro',t,n);
MCOST_INV.fx('elhydro_new',t,n)$(not tfix(t) and year(t) eq 2005) = valuein(2010, mcost_inv_valid_hydro('elhydro',tt,n));
MCOST_INV.fx('elhydro_new',t,n)$(not tfix(t) and year(t) gt 2020) = valuein(2020, mcost_inv_valid_hydro('elhydro',tt,n));
MCOST_INV.fx('elhydro_old',t,n)$(not tfix(t)) = MCOST_INV.lo('elhydro_new',t,n);

I_EN.fx('elhydro_new',t,n)$(year(t) eq 2020) = 1e-9;

I_EN.fx('elhydro_new',t,n)$(year(t) ge 2025 and year(t) lt 2050) = valuein(2005, k_en0('elhydro_old',tt,n)) *
                             k_en_hydro(n) *
                             valuein(2020, mcost_inv_valid_hydro('elhydro',tt,n)) *
                             %hydro_mul1% * (1 - (1 - delta_en0('elhydro_new',n))**5) /
                             (1 - (1 - %hydro_mul1%)**5) *
                             (1 - (1 - %hydro_mul1%)**(5 * 10)) /
                             (1 - (1 - delta_en0('elhydro_new',n))**(5 * 10))
;

I_EN.fx('elhydro_new',t,n)$(year(t) ge 2050) = valuein(2005, k_en0('elhydro_old',tt,n)) *
                             k_en_hydro(n) *
                             valuein(2020, mcost_inv_valid_hydro('elhydro',tt,n)) *
                             %hydro_mul2% * (1 - (1 - delta_en0('elhydro_new',n))**5) /
                             (1 - (1 - %hydro_mul2%)**5) *
                             (1 - (1 - %hydro_mul2%)**(5 * 10)) /
                             (1 - (1 - delta_en0('elhydro_new',n))**(5 * 10))
;


* Scaling for the solver
K_EN.scale('elhydro_old',t,n) = 1e-3;
K_EN.scale('elhydro_new',t,n) = 1e-3;

Q.scale('ces_elhydro',t,n) = 1e-3;

Q_EN.scale('elhydro',t,n) = 1e-3;
Q_EN.scale('elhydro_new',t,n) = 1e-3;
Q_EN.scale('elhydro_old',t,n) = 1e-3;

$endif
