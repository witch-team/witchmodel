*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_elbio.gms
* Bioenergy power plant
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set fuel / biomass 'solid and liquid biomass'/;

set j 'Energy Technology Sectors' /
    elpb
    elpb_new
    elpb_old
    elbigcc
/;

set jreal(j) 'Actual Energy Technology Sectors' /
    elpb_new
    elpb_old
    elbigcc
/;

set jel(jreal) 'Electrical Actual Energy Technology Sectors' /
    elpb_new
    elpb_old
    elbigcc
/;

set jel_bio(jel) 'Biomass power plants' /
    elpb_new
    elpb_old
    elbigcc
/;

set jfed(jreal) 'Actual Energy Technology Sectors fed by PES' /
    elpb_new
    elpb_old
    elbigcc
/;

set jinv(jreal) 'Electrical Actual Energy Technology Sectors with investments' /
    elpb_new
    elbigcc
/;

set jold(jel) 'Old Electrical Actual Energy Technology Sectors' /
    elpb_old
/;

set jel_ren(jel) 'Renewable power generation technologies' /
    elpb_new
    elpb_old
    elbigcc
/;

set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
    elcoalbio.elpb
    elpb.(elpb_new, elpb_old)
    eligcc.elbigcc
/;

set jcalib /elpb/;

set map_calib(jcalib,jreal) /
elpb.(elpb_old, elpb_new)
/;

set ices_el(iq) / ces_elpb /;

set map_ices_el(ices_el,j) / ces_elpb.elpb /;

set jel_firm(jel) 'Firm, non intermittent technologies' /
    elpb_new, elpb_old, elbigcc
/;

set jel_stdgrid(jel) 'Technologies requiring standard grid infrastructure (i.e. no W&S)' /
    elpb_new, elpb_old, elbigcc
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

* Fix 'elpb_old' to its maximum production
Q_EN.fx('elpb_old',t,n)$(K_EN.l('elpb_old',tfirst,n) gt 1e-5) = mu('elpb_old',t,n) * K_EN.l('elpb_old',t,n);
* Q_EN.fx('elpb_new',t,n)$(year(t) gt 2010 and year(t) le 2020 and K_EN.l('elpb_old',tfirst,n) gt 1e-5) = max(1e-8, q_en_valid_weo('elpb',t,n) - Q_EN.l('elpb_old',t,n));
* Q_EN.fx('elpb_new',t,n)$(year(t) gt 2010 and year(t) le 2020 and K_EN.l('elpb_old',tfirst,n) le 1e-5) = q_en_valid_weo('elpb',t,n);

* * 2005 capacitities are fixed to historical
* K_EN.fx('elpb_new',t,n)$(year(t) eq 2005) = K_EN.lo('elpb_new',t,n); 


$endif
