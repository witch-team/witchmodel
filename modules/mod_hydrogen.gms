*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_hydrogen.gms
* Hydrogen
* Disable with --noh2=1
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set j /
h2       # Total Hydrogen
soec     # Solid oxide electrolyzer (SOEC) for hydrogen production
pem      # Proton exchange membrane (PEM) electrolyzer for hydrogen production
sgr      # Steam gas reforming without ccs for hydrogen production
sgr_ccs  # Steam gas reforming with ccs for hydrogen production
h2_rf    # Hydrogen Refueling station
h2_pipe  # Hydrogen pipelines 
/; # provides a Q_EN

set jreal(j) /
soec 
pem
sgr
sgr_ccs
h2_rf   
h2_pipe  
/; # provides a K_EN, MCOST_INV, delta_en and oem

set jmcost_inv /
soec
pem
sgr
sgr_ccs
h2_rf
h2_pipe
/; # MCOST_INV defined in the module

set jinv(jreal) /
soec
pem
sgr
sgr_ccs
h2_rf 
h2_pipe
/; # provides a I_EN

set jh2(j) 'Technologies to produce H2' /
soec
pem
sgr
sgr_ccs
/;

set jreal_h2(jreal) /
soec
pem
sgr
sgr_ccs
h2_rf 
h2_pipe
/;

jmcost_inv(jreal_h2) = yes;

set jelh2(j) /eligcc, elnuclear, elwind, elpv, elcsp, elgasccs/;
set jnelh2(j) /nelgas/;
set iq /ces_nelgas/;

set ices_h2(ices_el) /
    ces_elpb
    ces_elpc
    ces_elgas
    ces_elnuclearback
    ces_elwind
    ces_elpv
    ces_elcsp
/;

set el_out / 
h2_pem
h2_soec
/;

set e / 
co2_sgr_ccs # CO2 emissions sequestrated from steam gas reforming for hydrogen production
/;
set sink(e)   / co2_sgr_ccs /;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    ccs.co2_sgr_ccs
    co2_ffi_ccs.co2_sgr_ccs
/;

set nel_out /
sgr
sgr_ccs
/;

* Transportation hydrogen storage unit
set j / str_h2_pem_tra, str_h2_soec_tra /;
set j_stor(j) / str_h2_pem_tra, str_h2_soec_tra /;
set map_stor_curt(j_stor,curt_type) / str_h2_pem_tra.seasonal, str_h2_soec_tra.seasonal /;

*------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin %datapath%data_mod_hydrogen
Parameter h2_loc_factor_pipe(t,n) 'Location factor for different construction costs over regions';
$loaddc h2_loc_factor_pipe
$gdxin

scalar el2th /0.7/; #needed thermal energy coefficient for reforming process

lifetime(jh2,n) = 25;
lifetime('h2_rf',n) = 25;
lifetime('h2_pipe',n) = 40;

scalar rf_mcost_inv 'Capital costs of refueling stations [T$/MTon]' /0.002191781/;
scalar pipe_mcost_inv 'Construction costs of pipelines [T$/Mm]' /0.001219/;

parameter h2_oem(jreal_h2);
h2_oem('sgr') = 0.04;
h2_oem('sgr_ccs') = 0.04 ;
h2_oem('pem') = 0.04 ;
h2_oem('soec') = 0.04 ;
scalar pipe_oem /0.05/;
scalar rf_oem /0.05/;

scalar h2_twh2mton /0.0297/;
scalar pipe_twh2mm /0.055/;

* Electricity Efficiency of transportation hydrogen storage unit
str_eff('str_h2_pem_tra',t,n)$(year(t) le 2025) = 0.75;
str_eff('str_h2_pem_tra',t,n)$(year(t) ge 2025 and year(t) le 2050) = 0.85;
str_eff('str_h2_pem_tra',t,n)$(year(t) ge 2050) = 0.90;
str_eff('str_h2_soec_tra',t,n)$(year(t) le 2025) = 0.75;
str_eff('str_h2_soec_tra',t,n)$(year(t) ge 2025 and year(t) le 2050) = 0.85;
str_eff('str_h2_soec_tra',t,n)$(year(t) ge 2050) = 0.90;

parameter csi_h2(*,t,n) 'Energy efficiency of hydrogen technologies' ;
csi_h2('soec',t,n) $(year(t) le 2025) = 0.77 ;
csi_h2('soec',t,n) $(year(t) ge 2025 and year(t) le 2050) = 0.8 ;
csi_h2('soec',t,n) $(year(t) ge 2050) = 0.85 ;
csi_h2('pem',t,n) $(year(t) le 2025) = 0.60 ;
csi_h2('pem',t,n) $(year(t) ge 2025 and year(t) le 2050) = 0.65 ;
csi_h2('pem',t,n) $(year(t) ge 2050) = 0.70 ;
csi_h2('sgr',t,n) $(year(t) le 2025) = 0.75 ;
csi_h2('sgr',t,n) $(year(t) ge 2025) = 0.80 ;
csi_h2('sgr_ccs',t,n) $(year(t) le 2025) = 0.70 ;
csi_h2('sgr_ccs',t,n) $(year(t) ge 2025) = 0.75 ;

parameter mu_h2(jh2,t,n) 'Operational hours per year for hydrogen technologies';
mu_h2('pem',t,n) = 5000; # operational hours / year
mu_h2('soec',t,n) = 5000; # operational hours / year
mu_h2('sgr',t,n) = 5000; # operational hours / year
mu_h2('sgr_ccs',t,n) = 5000; # operational hours / year

*Gas to liquid energy losses of hydrogen
scalar g2l_loss /0.65/ ;

parameter free_pem_growth ;
parameter free_soec_growth ;
scalar pem_inv0 /1.6/;
scalar soec_inv0 /4.2/;

free_pem_growth = 0.0005 ; 
free_soec_growth = 0.0005 ; 

* Learning rates for PEM electrolyzer
* Source: https://pubs.rsc.org/en/content/articlelanding/2023/ee/d3ee01208e
rd_coef('pem','lbd') = log2(0.8615);

* Learning rates for SOC electrolyzer (SOEC)
* Source: https://pubs.rsc.org/en/content/articlelanding/2023/ee/d3ee01208e
rd_coef('soec','lbd') = log2(0.8327);

*------------------------------------------------------------------------
$elseif %phase%=='compute_data'

delta_en(jreal_h2,t,n) = depreciation_rate(jreal_h2);

*------------------------------------------------------------------------------
$elseif %phase%=='vars'

K_EN.fx('h2_rf',t,n)$(tfirst(t)) = 0.02; #0.05 is TWh of USA in tfirst which is highest initial demand
K_EN.fx('h2_pipe',t,n)$(tfirst(t)) = 0.02; #0.05 is TWh of USA in tfirst which is highest initial demand

MCOST_INV.lo('pem',t,n) = 0.05;
MCOST_INV.lo('soec',t,n) = 0.05;
MCOST_INV.l('pem',t,n) = pem_inv0;
MCOST_INV.l('soec',t,n) = soec_inv0;

MCOST_INV.fx('sgr',t,n)$(year(t) lt 2050) = 0.7;
MCOST_INV.fx('sgr',t,n)$(year(t) ge 2050) = 0.5;
MCOST_INV.fx('sgr_ccs',t,n)$(year(t) lt 2050) = 0.7;
MCOST_INV.fx('sgr_ccs',t,n)$(year(t) ge 2050) = 0.5;

* Fix electricity demand to zero when nodes are not connected
QEL_OUT.fx('h2_pem',ices_el,t,n)$(not ices_h2(ices_el)) = 0;
QEL_OUT.fx('h2_soec',ices_el,t,n)$(not ices_h2(ices_el)) = 0;

MCOST_INV.fx('h2_rf',t,n) = rf_mcost_inv * h2_twh2mton;
MCOST_INV.fx('h2_pipe',t,n) = pipe_mcost_inv * pipe_twh2mm * h2_loc_factor_pipe(t,n);

* Disable hydrogen
$ifthen.x set noh2
I_EN.up('soec',t,n)$(not tfix(t)) = 1e-7;
I_EN.up('pem',t,n)$(not tfix(t)) = 1e-7;
I_EN.up('sgr',t,n)$(not tfix(t)) = 1e-7;
I_EN.up('sgr_ccs',t,n)$(not tfix(t)) = 1e-7;

K_EN.fx('soec',t,n)$(tfirst(t)) = 0.02;
K_EN.fx('pem',t,n)$(tfirst(t)) = 0.02;
K_EN.fx('sgr',t,n)$(tfirst(t)) = 0.02;
K_EN.fx('sgr_ccs',t,n)$(tfirst(t)) = 0.02;
$endif.x

*------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_en_mu_el_%clt%
eqq_en_mu_el2_%clt%
eqq_en_mu_sgr_%clt%
eqq_en_mu_sgr_ccs_%clt%
eqq_en_mu_rf_%clt%
eqq_en_mu_pipe_%clt%
eqq_elh2_pem_%clt%
eqq_elh2_soec_%clt%
eqq_nelh2_%clt%
eqq_nelh2_ccs_%clt%
eqh2%clt%
eqcost_emi_sinks_sgr_%clt%
eqq_emi_sgr_%clt%
eq_emi_stor_sgr_%clt%
eqq_h2_need_%clt%
*------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Capacity limits of pem electrolysers
eqq_en_mu_el_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('pem',t,n) + Q_EN('str_h2_pem',t,n) =l= K_EN('pem',t,n) * mu_h2('pem',t,n);

* Capacity limits of soec electrolysers
eqq_en_mu_el2_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('soec',t,n) + Q_EN('str_h2_soec',t,n) =l= K_EN('soec',t,n) * mu_h2('soec',t,n);

* Capacity limits of gas reformers
eqq_en_mu_sgr_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('sgr',t,n) =l= K_EN('sgr',t,n) * mu_h2('sgr',t,n);

* Capacity limits of steam gas reformers
eqq_en_mu_sgr_ccs_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('sgr_ccs',t,n) =l= K_EN('sgr_ccs',t,n) * mu_h2('sgr_ccs',t,n);

* Capacity limits of refueling stations
eqq_en_mu_rf_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('h2',t,n) * h2_twh2mton =l= K_EN('h2_rf',t,n);

* Capacity limits of pipelines
eqq_en_mu_pipe_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('h2',t,n) * pipe_twh2mm =l= K_EN('h2_pipe',t,n);

* Efficiency of pem electrolysers
eqq_elh2_pem_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_EN('pem',t,n) =e= (sum(ices_h2(ices_el), QEL_OUT('h2_pem',ices_el,t,n)) + Q_EN('str_h2_pem_tra',t,n)) * csi_h2('pem',t,n); 

* Efficiency of soec electrolysers
eqq_elh2_soec_%clt%(t,n)$(mapn_th('%clt%'))..
     Q_EN('soec',t,n) =e= (sum(ices_h2(ices_el), QEL_OUT('h2_soec',ices_el,t,n)) + Q_EN('str_h2_soec_tra',t,n)) * csi_h2('soec',t,n); 

* Efficiency of steam gas reforming
eqq_nelh2_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('sgr',t,n) * el2th =e= sum(jnelh2, QNEL_OUT('sgr',jnelh2,t,n)) * csi_h2('sgr',t,n);

* Efficiency of steam gas reforming + ccs
eqq_nelh2_ccs_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EN('sgr_ccs',t,n) * el2th =e= sum(jnelh2, QNEL_OUT('sgr_ccs',jnelh2,t,n)) * csi_h2('sgr_ccs',t,n);

* H2 demand equals h2 production
eqh2%clt%(t,n)$(mapn_th('%clt%'))..
    sum(jh2, Q_EN(jh2,t,n)) * g2l_loss =e= Q_EN('h2',t,n);

#this part is for ccs gas reforming
* Compute the total cost of emissions
eqcost_emi_sinks_sgr_%clt%(t,n)$(mapn_th('%clt%'))..
    COST_EMI('co2_sgr_ccs',t,n) =e= sum(ccs_stor, Q_CCS('co2_sgr_ccs',ccs_stor,t,n) * ccs_stor_cost(ccs_stor,n) * c2co2);

* Compute the total amount of emissions stored by ccs for sgr
eqq_emi_sgr_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_sgr_ccs',t,n) =e= - sum(jnelh2, QNEL_OUT('sgr_ccs',jnelh2,t,n)) * emi_capt('gas') * ccs_capture_eff('sgr_ccs');

* Allocation of sgr CCS emissions to storage
eq_emi_stor_sgr_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_sgr_ccs',t,n) =e= - sum(ccs_stor, Q_CCS('co2_sgr_ccs',ccs_stor,t,n));  

*-  Hydrogen consumption
eqq_h2_need_%clt%(t,n)$(mapn_th('%clt%'))..
            (  (K_EN('fcv_stfr',t,n) * fuel_cons_stfr('fcv_stfr',t,n)) +
               (K_EN('fcv',t,n)* fuel_cons('fcv',t,n)) +
                sum(jbunk,BUNK_FUEL_H2(jbunk,t,n)))/ EFF_FC(t,n) =e= 
                Q_EN('h2',t,n) 
                ;
*------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

oem(jreal_h2,t,n) = h2_oem(jreal_h2) * MCOST_INV.l(jreal_h2,t,n);
oem('h2_rf',t,n) = rf_oem * MCOST_INV.l('h2_rf',t,n);
oem('h2_pipe',t,n) = pipe_oem * MCOST_INV.l('h2_pipe',t,n);

* Cumulative capacity of PEM electrolyzer
* Source: https://pubs.rsc.org/en/content/articlelanding/2023/ee/d3ee01208e#
wcum('pem',t) = 0;
wcum('pem',t)$(year(t) eq 2005) = 0.036 * 1e-3; # MW to TW
wcum('pem',t)$(year(t) eq 2010) = 0.314 * 1e-3; # MW to TW
wcum('pem',t)$(year(t) eq 2015) = 8.785 * 1e-3; # MW to TW
wcum('pem',t)$(year(t) eq 2020) = 94.08 * 1e-3; # MW to TW
loop((tm1,t)$(pre(tm1,t) and year(t) gt 2020),
    wcum('pem',t) = tlen(t) * sum(n, div0((I_EN.l('pem',t,n) + I_RHC.l('pem',t,n)) , MCOST_INV.l('pem',t,n))) + wcum('pem',tm1);
);

* PEM electrolyzer investment cost
MCOST_INV.fx('pem',t,n)$(not tfix(t) and year(t) le 2020) = pem_inv0;
MCOST_INV.fx('pem',t,n)$(not tfix(t) and year(t) gt 2020) = max(0.05, 
                        pem_inv0 * (wcum('pem',t) / valuein(2020, wcum('pem',tt)))**(rd_coef('pem','lbd')));

* Cumulative capacity of SOC electrolyzer
* Source: https://pubs.rsc.org/en/content/articlelanding/2023/ee/d3ee01208e#
wcum('soec',t) = 0;
wcum('soec',t)$(year(t) eq 2010) = 0.04 * 1e-3; # MW to TW
wcum('soec',t)$(year(t) eq 2015) = 0.17 * 1e-3; # MW to TW
wcum('soec',t)$(year(t) eq 2020) = 1.63 * 1e-3; # MW to TW
loop((tm1,t)$(pre(tm1,t) and year(t) gt 2020),
    wcum('soec',t) = tlen(t) * sum(n, div0((I_EN.l('soec',t,n) + I_RHC.l('soec',t,n)) , MCOST_INV.l('soec',t,n))) + wcum('soec',tm1);
);

* SOC electrolyzer investment cost
MCOST_INV.fx('soec',t,n)$(not tfix(t) and year(t) le 2020) = soec_inv0;
MCOST_INV.fx('soec',t,n)$(not tfix(t) and year(t) gt 2020) = max(0.05, 
                         soec_inv0 * (wcum('soec',t) / valuein(2020, wcum('soec',tt)))**(rd_coef('soec','lbd')));

K_EN.lo('soec',t,n)$(not tfirst(t)) = 0;
K_EN.lo('str_h2_soec',t,n)$(not tfirst(t)) = 0;

*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

csi_h2
el2th
g2l_loss
h2_loc_factor_pipe
h2_oem
jh2
jnelh2
jreal_h2
pipe_mcost_inv
pipe_oem
rf_mcost_inv
rf_oem

$endif
