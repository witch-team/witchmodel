*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_fgases.gms
* F-gases
* - LLF
* - SLF
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Define the fgases baseline data source
$setglobal fgasesbaseline ssp2
$if %baseline%=='ssp1' $setglobal fgasesbaseline %baseline%
$if %baseline%=='ssp3' $setglobal fgasesbaseline %baseline%
$if %baseline%=='ssp4' $setglobal fgasesbaseline ssp1
$if %baseline%=='ssp5' $setglobal fgasesbaseline ssp3

$elseif %phase%=='sets'

set e /
pfc
c2f6 
c6f14 
cf4
hfc
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23
hfc245fa
hfc32
hfc43-10
sf6
f-gases
/;

set ghg(e) 'Greenhouse Gases' /
c2f6 
c6f14 
cf4
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23 
hfc245fa
hfc32 
hfc43-10 
sf6
/;

set e_tax(e) 'Taxed emissions' /
c2f6 
c6f14 
cf4
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23 
hfc245fa
hfc32 
hfc43-10 
sf6
/;

set fgases(e) 'Green-House Gases' /
c2f6 
c6f14 
cf4 
hfc125 
hfc134a 
hfc143a
hfc227ea
hfc23 
hfc245fa
hfc32 
hfc43-10 
sf6
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    kghg.(c2f6,c6f14,cf4,hfc125,hfc134a,hfc143a,hfc227ea,hfc23,hfc245fa,hfc32,hfc43-10,sf6)
    hfc.(hfc143a, hfc227ea, hfc134a, hfc125, hfc43-10, hfc32, hfc23, hfc245fa)
    pfc.(c2f6,c6f14,cf4)
    f-gases.(c2f6,c6f14,cf4,hfc125,hfc134a,hfc143a,hfc227ea,hfc23,hfc245fa,hfc32,hfc43-10,sf6)
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Baseline emissions
parameter fgases_baseline(e,t,n) 'Baseline f-gases emissions for MAC [GTonCeq]';
load_from_ssp(fgases_baseline,'e,t,n',%fgasesbaseline%,mod_fgases)

parameter fgases_baseline_valid(e,t,n) 'Baseline f-gases emissions for MAC [GTonCeq]';
fgases_baseline_valid(e,t,n) = fgases_baseline(e,t,n);

$gdxin '%datapath%data_validation'
parameter q_emi_valid_fgases;
$loaddc q_emi_valid_fgases=q_emi_valid_primap
$gdxin

q_emi_valid_fgases('pfc',t,n)$(year(t) le 2025 and q_emi_valid_fgases('pfc',t,n) le 0) = 1e-6;

* Calibrate f-gases emissions on PRIMAP
*hfc
fgases_baseline(e,t,n)$(year(t) le 2025 and map_e('hfc',e)) = q_emi_valid_fgases('hfc',t,n) * fgases_baseline_valid(e,t,n) / sum(ee$map_e('hfc',ee), fgases_baseline_valid(ee,t,n));
fgases_baseline(e,t,n)$(year(t) gt 2025 and map_e('hfc',e)) = fgases_baseline_valid(e,t,n) * valuein(2025, q_emi_valid_fgases('hfc',tt,n) / sum(ee$map_e('hfc',ee), fgases_baseline_valid(ee,tt,n)));
*pfc
fgases_baseline(e,t,n)$(year(t) le 2025 and map_e('pfc',e)) = q_emi_valid_fgases('pfc',t,n) * fgases_baseline_valid(e,t,n) / sum(ee$map_e('pfc',ee), fgases_baseline_valid(ee,t,n));
fgases_baseline(e,t,n)$(year(t) gt 2025 and map_e('pfc',e)) = fgases_baseline_valid(e,t,n) * valuein(2025, q_emi_valid_fgases('pfc',tt,n) / sum(ee$map_e('pfc',ee), fgases_baseline_valid(ee,tt,n)));
*sf6
fgases_baseline('sf6',t,n)$(year(t) le 2025) = q_emi_valid_fgases('sf6',t,n);
fgases_baseline('sf6',t,n)$(year(t) gt 2025) = fgases_baseline_valid('sf6',t,n) * valuein(2025, q_emi_valid_fgases('sf6',tt,n) / fgases_baseline_valid('sf6',tt,n));

* Extrapolation post-2100
fgases_baseline(e,t,n)$(year(t) gt 2100) = max(0,valuein(2100, fgases_baseline(e,tt,n)) +
                                           (4.516 * exp(-0.2 * (year(t) - 2100)) * 
                                           (1.2214 * exp(0.2 * (year(t) - 2100))-1)-1) *
                                           smax((tt,tm1)$(year(tt) eq 2100 and pre(tm1,tt)), fgases_baseline(e,tt,n) - fgases_baseline(e,tm1,n)) / tlen(t));

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

Q_EMI.fx(fgases,t,n)$(year(t) le 2025) = fgases_baseline(fgases,t,n);
Q_EMI.lo(fgases,t,n)$(year(t) > 2025)  = 0.05 * fgases_baseline(fgases,t,n);

* Ensure baseline emissions are equal to exogenous assumptions
BAU_Q_EMI.fx(fgases,t,n) = fgases_baseline(fgases,t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

fgases
fgases_baseline

$endif
