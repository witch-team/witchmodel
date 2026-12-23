*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_static.gms
* Calibration of CES parameters in base year
*
* Usage: --static_calibration=1
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

*$setglobal use_capital
$setglobal error_tolerance_q0    0.1
$setglobal error_tolerance_alpha 0.5

$setglobal caliboutgdx %datapath%data_calib.gdx


* Macros
$macro weighted_jel_fed_k(arg) (sum((jfed,jel,jel2)$(sameas(jfed,jel) and map_jnode_jel(jnode,jel2) and map_jel_jelparam(jel2,jel)), (&arg)*k_en0(jel2,t,n))/sum((jel,jel2)$(map_jnode_jel(jnode,jel2) and map_jel_jelparam(jel2,jel)), k_en0(jel2,t,n)))
$macro weighted_jel_notfed_k(arg) (sum((jel,jel2)$(map_jnode_jel(jnode,jel2) and map_jel_jelparam(jel2,jel)), (&arg)*k_en0(jel2,t,n))/sum((jel,jel2)$(map_jnode_jel(jnode,jel2) and map_jel_jelparam(jel2,jel)), k_en0(jel2,t,n)))

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

* Production functions nodes
* node -> inode
set inode 'Nodes used in static calibration' /
    y       'Production'
    k       'Capital'
    l       'Labor'
    kl      'Aggregate Capital-Labor'
    fen     'Final energy services'
    krd_en  'Energy R&D capital'
    en      'Energy'
    nel     'Non-electric energy'
    el      'Electricity'
    elhydro 'Electricy from hydroplants'
    el2
    elffren
    elnuclearback
    elintren
    elwind  'Electricity from windmill'
    elpv    'Electricity from photovoltaics'
    elcsp   'Electricity from concentrated solar power'
    elff
    elcoalbio
    elpc    'Electricity from coal'
    elpb    'Electricity from biomass'
    eloil   'Electricity from oil plant'
    elgas   'Electricity from gas plant'
    nelcoal 'Coal (for non-electric use)'
    nelog
    neloil  'Oil (for non-electric use)'
    nelgas  'Gas (for non-electric use)'
    nelsolidbio 'Solid biomass'
    neltrbiofuel 'Traditionnal biofuel'
/;
alias(inode,inode2,inode3);

* Nodes using a ces equation
set ces_node(inode) /
    y
    fen
    en
    el2
    elff
    nelog
    elffren
    elintren
    elcoalbio
/;

* Nodes using a cobb-douglas equation
set cobb_node(inode) /
    kl
/;

* Nodes using a linear equation
set lin_node(inode) /
    el, nel
/;

* Map inode to its children in the production nest tree
set map_tree_nodes(inode,inode2) /
    y.(fen, kl)
    kl.(k, l)
    fen.(en, krd_en)
    en.(el, nel)
    el.(el2, elhydro)
    el2.(elffren, elnuclearback)
    elffren.(elff, elintren)
    elintren.(elwind, elpv, elcsp)
    elff.(elcoalbio, eloil, elgas)
    elcoalbio.(elpc, elpb)
    nel.(nelcoal, nelog)
    nelog.(neloil, nelgas, nelsolidbio)
/;

* inode w/ corresponding jel(s)
set jnode(inode) / elintren, elwind, elpv, elcsp, elnuclearback, elhydro,
                   elpc, elpb, eloil, elgas, nelcoal, nelog,
                   neloil, nelgas, nelsolidbio/;

* jnode electric
set jelnode(jnode) / elwind, elpv, elcsp, elnuclearback, elhydro,
                     elpc, elpb, eloil, elgas /;

* jnode non-electric
set jnelnode(jnode) / nelcoal, neloil, nelgas, nelsolidbio /;

* jnode w/ corresponding fuel(s)
set jfednode(jnode) / elnuclearback, elpc, elpb, eloil, elgas, nelcoal,
                     neloil, nelgas, nelsolidbio /;

* Map jnode to corresponding jel(s)
set map_jnode_jel(jnode,jel) /
    elintren.(elwindon,elwindoff,elpv,elcsp)
    elwind.(elwindon,elwindoff)
    elpv.elpv
    elcsp.elcsp
    elnuclearback.(elnuclear_new,elnuclear_old)
    elhydro.(elhydro_new,elhydro_old)
    elpc.(elpc_new,elpc_old,elcigcc,elpc_ccs,elpc_oxy)
    elpb.(elpb_new,elpb_old,elbigcc)
    eloil.(eloil_new,eloil_old)
    elgas.(elgastr_new,elgastr_old,elgasccs)
    /;

* Map jnode to fuel used by jnode
set map_jnode_fuel(jnode,fuel) /
    elnuclearback.uranium
    (elpc,nelcoal).coal
    (eloil,neloil).oil
    (elgas,nelgas).gas
    (elpb,nelsolidbio).solidbio
/;

* Map jfednode to its jel old corresponding entry
set map_jfednode_jel_old(jnode,jel) /
    elnuclearback.elnuclear_old
    elpc.elpc_old
    elpb.elpb_old
    eloil.eloil_old
    elgas.elgastr_old
/;

* Map jel to the jel index to be used in weighted_jel_k
set map_jel_jelparam(jel,jel2) /
elpc_new.elpc_new
elpc_old.elpc_new
elpb_new.elpb_new
elpb_old.elpb_new
elcigcc.elcigcc
elpc_ccs.elpc_ccs
elpc_oxy.elpc_oxy
elbigcc.elbigcc
eloil_new.eloil_new
eloil_old.eloil_new
elgastr_new.elgastr_new
elgastr_old.elgastr_new
elgasccs.elgasccs
elhydro_new.elhydro_new
elhydro_old.elhydro_new
elnuclear_new.elnuclear_new
elnuclear_old.elnuclear_new
elpv.elpv
elcsp.elcsp
elwindon.elwindon
elwindoff.elwindoff
/;

set jtrans / trad_cars, trad_stfr /;

set ierr / p0, q0, alpha /;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter p0(inode,t,n);
p0(inode,t,n) = na;

$gdxin '%datapath%data_calib_static.gdx'

parameter q_cali00(inode,t,n) 'Base year calibration values for production function nodes';

parameter q_cali_2005(*,n) 'Base year calibration values for production function nodes';
$loaddc q_cali_2005=q_cali00

q_cali00(inode,tcalib,n) = q_cali_2005(inode,n);

parameter mcost_inv00(jel,n) 'Cost of investment [T$/TW]';
$load mcost_inv00

mcost_inv0(jel,t,n) = mcost_inv00(jel,n);

parameter oem00(jel,n) 'Cost of operation and mantainance [T$/TW-year]';
$loaddc oem00

oem0(jel,t,n) = oem00(jel,n);

parameter mu00(jel,n) 'Capacity factor of maximum production [TWh/TW]';
$load mu00

mu0(jel,t,n) = mu00(jel,n);

parameter k_en0(jel,t,n) 'Initial capacity [TW]';
* $loaddc k_en0

parameter csi00(fuel,jfed,n) 'Sectoral efficiency ratio [TWh/TWh]';
$loaddc csi00

csi0(fuel,jfed,t,n)$csi00(fuel,jfed,n) = csi00(fuel,jfed,n);

parameter wprice00(fuel) 'Price of fuels $/Wh';
$loaddc wprice00

parameter p_mkup00(fuel,n);
$loaddc p_mkup00

p_mkup0(fuel,t,n) = p_mkup00(fuel,n);

parameter fcost(fuel,t,n);
fcost(fuel,t,n)= wprice00(fuel) + p_mkup00(fuel,n);
fcost('oil',t,n)$fprice_valid_imf('oil',t)  = fprice_valid_imf('oil',t) + p_mkup00('oil',n);


* parameter q_extraction0(f,n);
* $loaddc q_extraction0

* parameter p0_feedback_2015(j,n);
* $loaddc p0_feedback_2015

* parameter q0_feedback_2015(j,n);
* $loaddc q0_feedback_2015

* parameter q_transport0(jtrans,n);
* $load q_transport0

* $if set ces_trans q_transport0(jtrans,n) = 0;

parameter calirho(inode);
$loaddc calirho

rho(inode,t) = calirho(inode);

$ifthen.uc set use_capital
* Capital calibration based on K0
set capitals /k/;
parameter capital_zero(capitals, n);
$loaddc capital_zero

$endif.uc

parameter q00(*,n)    'Base year values of calibration nodes';
$ifthen.cg not set calibgdx
$loaddc q00 = q0_start
q0(inode,tcalib,n)$q00(inode,n) = q00(inode,n);
$else.cg
$gdxin %calibgdx%
$loaddc q0
$endif.cg

$gdxin

* Compute depreciation rate using lifetime [TW/TW/yr]
delta_en0(jel,n) = depreciation_rate(jel);


$gdxin '%datapath%data_validation.gdx'
parameter k_en_valid_old(*,t,n);
parameter k_en_valid_tot(*,t,n);
parameter k_en_valid_irena(*,t,n);
parameter k_en_valid_iaea(*,t,n);
parameter q_en_valid_sta(*,t,n);
parameter q_en_valid_irena(*,t,n);
parameter q_in_valid_sta(*,t,n);
parameter q_fuel_valid_sta(*,t,n);
$loaddc k_en_valid_iaea
$loaddc k_en_valid_tot=k_en_valid_gem
$loaddc k_en_valid_irena=k_en_valid_irena
$loaddc q_en_valid_sta=q_en_valid_weo
$loaddc q_en_valid_irena=q_en_valid_irena
$loaddc q_in_valid_sta=q_in_valid_weo
$loaddc q_fuel_valid_sta=q_fuel_valid_weo
$gdxin

* Override Nuclear with IAEA statistics for capacities
k_en_valid_tot('elnuclear',t,n) = k_en_valid_iaea('elnuclear',t,n);

* Override Renewables+Hydro with IRENA statistics for capacities
k_en_valid_tot(jel_wind,t,n) = k_en_valid_irena(jel_wind,t,n);
k_en_valid_tot(jel_solar,t,n) = k_en_valid_irena(jel_solar,t,n);

k_en_valid_tot('elhydro',t,n) = k_en_valid_irena('elhydro',t,n);

* Ensure no zero values
q_en_valid_sta(jcalib,tcalib,n)$(q_en_valid_sta(jcalib,tcalib,n) eq 0) = 1e-8;

k_en0('elpb_old',t,n) = k_en_valid_tot('elpb',t,n);
k_en0('elpc_old',t,n) = k_en_valid_tot('elpc',t,n);
k_en0('eloil_old',t,n) = k_en_valid_tot('eloil',t,n);
k_en0('elgastr_old',t,n) = k_en_valid_tot('elgastr',t,n);
k_en0('elhydro_old',t,n) = k_en_valid_tot('elhydro',t,n);
k_en0('elnuclear_old',t,n) = k_en_valid_tot('elnuclear',t,n);

k_en0('elwindon',t,n) = max(1e-8, k_en_valid_irena('elwindon',t,n));
k_en0('elwindoff',t,n) = max(1e-8, k_en_valid_irena('elwindoff',t,n));
k_en0('elpv',t,n) = max(1e-8, k_en_valid_irena('elpv',t,n));
k_en0('elcsp',t,n) = max(1e-8, k_en_valid_irena('elcsp',t,n));

k_en0(jel,t,n)$(k_en0(jel,t,n) eq 0) = 1e-8;

csi0('coal','elpc_old',tcalib,n) = csi0('coal','elpc_new',tcalib,n);
csi0('coal','elpc_old',tcalib,n)$q_in_valid_sta('elpc',tcalib,n) = q_en_valid_sta('elpc',tcalib,n) / q_in_valid_sta('elpc',tcalib,n);

csi0('gas','elgastr_old',tcalib,n) = csi0('gas','elgastr_new',tcalib,n);
csi0('gas','elgastr_old',tcalib,n)$q_in_valid_sta('elgastr',tcalib,n) = q_en_valid_sta('elgastr',tcalib,n) / q_in_valid_sta('elgastr',tcalib,n);

csi0('oil','eloil_old',tcalib,n) = csi0('solidbio','elpb_new',tcalib,n);
csi0('oil','eloil_old',tcalib,n)$q_in_valid_sta('eloil',tcalib,n) = q_en_valid_sta('eloil', tcalib, n) / q_in_valid_sta('eloil', tcalib, n);

csi0('solidbio','elpb_old',tcalib,n) = csi0('solidbio','elpb_new',tcalib,n);
csi0('solidbio','elpb_old',tcalib,n)$q_in_valid_sta('elpb',tcalib,n) = q_en_valid_sta('elpb', tcalib, n) / q_in_valid_sta('elpb', tcalib, n);

csi0(fuel,jfed,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, csi0(fuel,jfed,tt,n));

q_cali00('l',tcalib,n) = l(tcalib,n);
q_cali00('y',tcalib,n) = ykali(tcalib,n);

q_en_valid_sta(jcalib,tcalib,n)$(q_en_valid_sta(jcalib,tcalib,n) eq 0) = 1e-8;
q_cali00('elhydro',tcalib,n) = q_en_valid_sta('elhydro',tcalib,n);
q_cali00('elwind',tcalib,n) = max(q_en_valid_sta('elwind',tcalib,n),1e-6);
q_cali00('elpv',tcalib,n) = max(q_en_valid_sta('elpv',tcalib,n),1e-6);
q_cali00('elcsp',tcalib,n) = max(q_en_valid_irena('elcsp',tcalib,n),1e-6);
q_cali00('elgas',tcalib,n) = q_en_valid_sta('elgastr',tcalib,n);
q_cali00('eloil',tcalib,n) = q_en_valid_sta('eloil',tcalib,n);
q_cali00('elnuclearback',tcalib,n) = q_en_valid_sta('elnuclear',tcalib,n);
q_cali00('elpb',tcalib,n) = q_en_valid_sta('elpb',tcalib,n);
q_cali00('elpc',tcalib,n) = q_en_valid_sta('elpc',tcalib,n);

q_cali00('nelcoal',tcalib,n) = q_fuel_valid_sta('coal',tcalib,n) - q_in_valid_sta('elpc',tcalib,n); # assume csi0 nelcoal is 1
q_cali00('nelgas',tcalib,n)$csi0('gas','elgastr_old',tcalib,n) = (q_fuel_valid_sta('gas',tcalib,n) - q_in_valid_sta('elgastr',tcalib,n)) * csi0('gas','nelgas',tcalib,n);
q_cali00('neloil',tcalib,n)$csi0('oil','eloil_old',tcalib,n) = (q_fuel_valid_sta('oil',tcalib,n) - q_in_valid_sta('eloil',tcalib,n)) * csi0('oil','neloil',tcalib,n);

q_cali00('nelsolidbio',tcalib,n)$(not trbio_countries(n)) = (q_fuel_valid_sta('solidbio',tcalib,n) -
                        q_en_valid_sta('elpb',tcalib,n) / csi0('solidbio','elpb_old',tcalib,n)) * csi0('solidbio','nelsolidbio',tcalib,n);

* Remove trbiomass
q_cali00('nelsolidbio',tcalib,n)$trbio_countries(n) =
                        (q_fuel_valid_sta('solidbio',tcalib,n) - neltrbiomass0(tcalib,n)
                        # use in power sector
                        - q_en_valid_sta('elpb',tcalib,n) / csi0('solidbio','elpb_old',tcalib,n)) * csi0('solidbio','nelsolidbio',tcalib,n);


* q_cali00('neltrbiofuel',tcalib,n) = q_en_valid_sta('trbiofuel',tcalib,n);
q_cali00('neltrbiofuel',tcalib,n) = 0;
map_tree_nodes('nelog','neltrbiofuel') = no;



parameter r0(n) 'Interest rate';
r0(n)$(oecd(n)) = 0.05;
r0(n)$(not oecd(n)) = 0.07;

* Final good depreciation
delta0(g) = 0.1;


loop((jel,jcalib)$(xiny(jel,jold) and xiny(jel,jreal) and map_calib(jcalib,jel)),
    mu0(jel,tcalib,n) = round((q_en_valid_sta(jcalib,tcalib,n)/k_en0(jel,tcalib,n)));
    mu0(jel,tcalib,n)$(q_en_valid_sta(jcalib,tcalib,n) eq 1e-8) = 8760;
    mu0(jel,tcalib,n)$(k_en0(jel,tcalib,n) eq 1e-8) = 8760;
);

* Override installation cost for fossil fuel electricity generation for the year 2021
parameter mcost_inv_valid_weo2021(jel,t,n) 'Cost of investment T$/TW - 2021 update for fossil fuel electricity generation';
$gdxin '%datapath%data_validation.gdx'
$load mcost_inv_valid_weo2021
$gdxin

mcost_inv0('elpc_new',tcalib,n) = valuein(2020,mcost_inv_valid_weo2021('elpc_new',tt,n));
mcost_inv0('elpc_new',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0('elpc_new',tt,n));
mcost_inv0('eloil_new',tcalib,n) = valuein(2020,mcost_inv_valid_weo2021('eloil_new',tt,n));
mcost_inv0('eloil_new',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0('eloil_new',tt,n));
mcost_inv0('elgastr_new',tcalib,n) = valuein(2020,mcost_inv_valid_weo2021('elgastr_new',tt,n));
mcost_inv0('elgastr_new',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0('elgastr_new',tt,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable R(n);
$ifthen.uc set use_capital
R.lo(n) = 1e-12;
R.up(n) = 1e5;
R.l(n) = r0(n)
$else.uc
R.fx(n) = r0(n)
$endif.uc

* In general, for each tree inode we have...
** a reference quantity
variable VARQ0(inode,t,n);
VARQ0.lo(inode,t,n) = 1e-8;
VARQ0.up(inode,t,n) = 1e5;
VARQ0.l(inode,t,n) = q00(inode,n);

VARQ0.fx(inode,t,n)$(q_cali00(inode,t,n) gt 0) = q_cali00(inode,t,n);
$if set transport_feedback VARQ0.fx('neltrbiofuel',t,n) = 0;

** a reference price
variable VARP0(inode,t,n) 'Price, for jnode USD2005/Wh';
VARP0.lo(inode,t,n) = 1e-8;
VARP0.l(inode,t,n) = 1e-3;
VARP0.up(inode,t,n) = 1e3;

* All the bundle inodes are assumed to have a reference price = 1
* VARQ0 will then represent the value of the sector in T$
VARP0.fx(inode,t,n)$(sum(inode2$map_tree_nodes(inode,inode2),1)) = 1;

VARP0.fx(jnode,t,n)$jnelnode(jnode) = sum(fuel$map_jnode_fuel(jnode,fuel),fcost(fuel,t,n)); #fuel

* Calculate intermittent renewables prices in 2015
parameter feedback_price(j,t,n);
parameter feedback_interest_rate(t,n);
parameter feedback_mu_wind(wind_class);
parameter feedback_wprice(*,t);
parameter feedback_mu_solar(solar_class,jel_solar);
variable FEEDBACK_MCOST_INV(jreal,t,n);
variable FEEDBACK_Q_EN_WINDON(wind_dist,wind_class,t,n);
variable FEEDBACK_Q_EN_PV(solar_dist,solar_class,t,n);
variable FEEDBACK_Q_EN_CSP(solar_dist,solar_class,t,n);
variable FEEDBACK_Q_EN(j,t,n);
variable FEEDBACK_Q_OUT(f,t,n);
variable FEEDBACK_Q_FUEL(fuel,t,n);
variable FEEDBACK_MCOST_FUEL(fuel,t,n);
parameters feedback_value(j,t,n),
           feedback_price_multiplier(n),
           total_feedback_value(t,n);

parameters old_p0(inode,t,n), old_q0(inode,t,n), old_alpha(inode,t,n);
old_p0(inode,t,n) = na;
old_q0(inode,t,n) = na;
old_alpha(inode,t,n) = na;

** an alpha
variable VARALPHA(inode,t,n);
VARALPHA.lo(inode,t,n) = 1e-8;
VARALPHA.up(inode,t,n) = 1;
VARALPHA.up(inode,t,n)$(sum(inode2$(map_tree_nodes(inode2,inode) and lin_node(inode2)),1)) = 1e3;
$ifthen.sg set calib_startgdx
parameter alpha_gdx(inode,n);
parameter q0_gdx(inode,n);
execute_load '%calib_startgdx%.gdx',
    alpha_gdx=alpha,
    q0_gdx=q0
;
VARALPHA.l(inode,t,n) = alpha_gdx(inode,t,n);
VARQ0.l(inode,t,n)$(VARQ0.lo(inode,t,n) lt VARQ0.up(inode,t,n)) = q0_gdx(inode,n);
$else.sg
VARALPHA.l(inode,t,n) = 0.5;
$endif.sg

*-------------------------------------------------------------------------------
* Equations
*-------------------------------------------------------------------------------

Equations
    eq_euler
    eq_value_shares
    eq_price_of_capital
    eq_price_of_capital_rnd
    eq_price_of_electricity_not_fed
    eq_price_of_electricity_fed
$if set use_capital eq_interest_rate
;

* Euler's homogeneous function theorem (degree 1)
eq_euler(inode,t,n)$(tcalib(t) and sum(inode2$map_tree_nodes(inode,inode2),1))..
    VARQ0(inode,t,n) =e= sum(inode2$map_tree_nodes(inode,inode2), VARQ0(inode2,t,n) * VARP0(inode2,t,n));

* Production functions value shares
eq_value_shares(inode2,inode,t,n)$(tcalib(t) and map_tree_nodes(inode2,inode))..
    VARALPHA(inode,t,n) =e= VARP0(inode,t,n) * VARQ0(inode,t,n) / VARQ0(inode2,t,n);

eq_price_of_capital(t,n)$tcalib(t)..
    VARP0('k',t,n) =e= R(n) + (1 - (1 - delta0('fg'))**tlen(tfirst)) / tlen(tfirst);

eq_price_of_capital_rnd(t,n)$tcalib(t)..
    VARP0('krd_en',t,n) =e= rd_crowd_out * (R(n) + (1 - (1 - rd_delta('en'))**tlen(tfirst)) / tlen(tfirst));

eq_price_of_electricity_not_fed(jnode,t,n)$(tcalib(t) and jelnode(jnode) and (not jfednode(jnode)) and (VARP0.lo(jnode,t,n) lt VARP0.up(jnode,t,n)))..
    VARP0(jnode,t,n) =e= weighted_jel_notfed_k(((R(n)+(1-(1-delta_en0(jel,n))**tlen(tfirst))/tlen(tfirst))*mcost_inv0(jel,t,n)+oem0(jel,t,n))/mu0(jel,t,n)); #capital+o&m

eq_price_of_electricity_fed(jnode,t,n)$(tcalib(t) and jelnode(jnode) and jfednode(jnode) and (VARP0.lo(jnode,t,n) lt VARP0.up(jnode,t,n)))..
    VARP0(jnode,t,n) =e= weighted_jel_fed_k(((R(n)+(1-(1-delta_en0(jel,n))**tlen(tfirst))/tlen(tfirst))*mcost_inv0(jel,t,n)+oem0(jel,t,n))/mu0(jel,t,n) + sum(fuel$(csi0(fuel,jfed,t,n) and map_jnode_fuel(jnode,fuel)), fcost(fuel,t,n)/csi0(fuel,jfed,t,n)));  #capital+o&m+fuel

$ifthen.uc set use_capital
* Define interest rate as variable
eq_interest_rate(t,n)..
R(n) =e= VARQ0('y',t,n) *
    VARALPHA('kl',t,n) *
    VARALPHA('k',t,n) *
    1 / capital_zero('k',t,n) -
    (1 - (1 - delta0('fg'))**tlen(tfirst)) / tlen(tfirst);
$endif.uc

model witch_static_cali /
    eq_euler
    eq_value_shares
    eq_price_of_capital
    eq_price_of_capital_rnd
    eq_price_of_electricity_not_fed
    eq_price_of_electricity_fed
$if set use_capital eq_interest_rate
      /;
witch_static_cali.solvelink=5;

*-------------------------------------------------------------------------------
$elseif %phase%=='policy'

errtol('q0') = %error_tolerance_q0%;
errtol('p0') = %error_tolerance_q0%;
errtol('alpha') = %error_tolerance_alpha%;

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* Update VARQ0 and VARP0 with feedbacks

** neloil
VARQ0.fx('neloil',tcalib,n) = q_cali00('neloil',tcalib,n) - q_fen_valid('road_trans','oil',tcalib,n);

VARQ0.fx('neloil',tcalib,n)$(VARQ0.l('neloil',tcalib,n) lt 0) = 0.5 * q_cali00('neloil',tcalib,n);

VARP0.fx('nelsolidbio',tcalib,n) = biomass_price('wbp2',tcalib);

** y
VARQ0.fx('y',tcalib,n) = q_cali00('y',tcalib,n)
        + sum(fuel, MCOST_FUEL.l(fuel,tcalib,n) * Q_FUEL.l(fuel,tcalib,n))
        - sum(extract(f), FPRICE.l(f,tcalib) * Q_OUT.l(f,tcalib,n))
;

** wage
VARP0.fx('l',tcalib,n) = 0.7*VARQ0.l('y',tcalib,n)/VARQ0.l('l',tcalib,n); #wage(n), eq35;

$ifthen.dr not set nosolve
solve witch_static_cali using cns;
abort$((witch_static_cali.solvestat ne 1) or ((witch_static_cali.modelstat ne %modelStat.solvedUnique%) and (witch_static_cali.modelstat ne %modelStat.solved%))) 'Model not optimal';
$endif.dr

alpha(inode,tcalib,n) = VARALPHA.l(inode,tcalib,n);
q0(inode,tcalib,n) = VARQ0.l(inode,tcalib,n);
p0(inode,tcalib,n) = VARP0.l(inode,tcalib,n);

* Extrapolation for post-calibration years
alpha(inode,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, VARALPHA.l(inode,tt,n));
p0(inode,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, VARP0.l(inode,tt,n));
q0(inode,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, VARQ0.l(inode,tt,n));
csi0(fuel,jfed,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, csi0(fuel,jfed,tt,n));
mu0(jel,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mu0(jel,tt,n));
mcost_inv0(j,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, mcost_inv0(j,tt,n));
oem0(jreal,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, oem0(jreal,tt,n));
p_mkup0(fuel,t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, p_mkup0(fuel,tt,n));


* Update already initializated variables and parameters dependent on new q0
K.fx('fg',tcalib,n) = q0('k',tcalib,n);

* Update errors
if(ord(siter)>1,
    allerr(run,siter,'p0') = 1e2*smax((inode,tcalib,n)$(old_p0(inode,tcalib,n)), abs(VARP0.l(inode,tcalib,n)/old_p0(inode,tcalib,n)-1));
    allerr(run,siter,'q0') = 1e2*smax((inode,tcalib,n)$(old_q0(inode,tcalib,n)), abs(VARQ0.l(inode,tcalib,n)/old_q0(inode,tcalib,n)-1));
    allerr(run,siter,'alpha') = 10*smax((inode,tcalib,n)$(old_alpha(inode,tcalib,n)), abs(VARALPHA.l(inode,tcalib,n)/old_alpha(inode,tcalib,n)-1));
);

old_p0(inode,t,n) = VARP0.l(inode,t,n);
old_q0(inode,t,n) = VARQ0.l(inode,t,n);
old_alpha(inode,t,n) = VARALPHA.l(inode,t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='finalize'

execute_unload '%caliboutgdx%', alpha, q0, rho, p0, delta0, mcost_inv0,
    p_mkup0, oem0, mu0, csi0, k_en0, delta_en0, rd_delta, rd_crowd_out,
    k_en_valid_old, k_en_valid_tot;

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

inode

$endif
