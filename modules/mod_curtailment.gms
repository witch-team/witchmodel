*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_curtailment.gms
* Curtailment + Storage
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set curt_type 'curtailment type' / 
seasonal
short-term
/;

set j /
str_phes    # Pumped Hydro Electrical Storage 
str_caes    # Compressed air electrical storage
str_lib     # Lithium-ion batteries

str_h2_pem      # Accumulator hydrogen storage unit 
str_h2_soec      # Accumulator hydrogen storage unit 
/; # provides a Q_EN

set jreal(j) / 
str_phes
str_caes    
str_lib 
str_h2_pem
str_h2_soec
/; # provides a K_EN, MCOST_INV, delta_en and oem

set jinv(jreal) /
str_phes
str_caes
str_lib 
str_h2_pem
str_h2_soec
/; # provides a I_EN

set jel(jreal) /
str_phes
str_caes
str_lib
str_h2_pem
str_h2_soec
/;

set j_stor(j) 'storage technologies' / 
str_phes
str_caes
str_lib
str_h2_pem
str_h2_soec
/;

set jreal_stor(jreal) /
str_phes
str_caes
str_lib
str_h2_pem
str_h2_soec
/;

set jel_stor(jel) /
str_phes
str_caes
str_lib
str_h2_pem
str_h2_soec
/;

jmcost_inv(jreal_stor) = yes;

set map_stor_curt(j_stor,curt_type) /
str_phes.short-term
str_caes.short-term
str_lib.short-term
str_h2_pem.seasonal
str_h2_soec.seasonal
/;

set j_curt(j) 'technologies producing curtailement' / /;

*------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_curtailment'

parameter curt_coeff(n) 'Curtailment coefficient'
$loaddc curt_coeff
$gdxin
;

parameter curt_share(curt_type) /
short-term 0.66
seasonal 0.33
/;

scalar str_cost_h2 'cost of storage of hydrogen [T$/TWh]' ;
* Source: https://www.nrel.gov/docs/fy10osti/46719.pdf
str_cost_h2 = 0.000025 ;

* Lifetime of storage [Years] (Source: Mercury project)
lifetime('str_phes',n) = 45;
lifetime('str_caes',n) = 35;
lifetime('str_lib',n) = 20;
lifetime('str_h2_pem',n) = 25;
lifetime('str_h2_soec',n) = 25;

parameter str_cost_2005(jreal_stor) 'Power costs related to short-time storage in 2005 [$/W]' ;
str_cost_2005('str_phes') = 0.5346;
str_cost_2005('str_caes') = 0.8536;
str_cost_2005('str_lib') = 0.4618;

parameter str_costred(jreal_stor,t,n) 'cost reduction rate for short storage methods' ;
str_costred('str_phes',t,n) = 0;
str_costred('str_caes',t,n) = -0.12;
str_costred('str_lib',t,n) = -0.19;

parameter str_eff(j_stor,t,n) 'electricity efficiency of storage [W/W]';
str_eff(j_stor,t,n) = 1; # default
str_eff('str_h2_pem',t,n)$(year(t) le 2025) = 0.75;
str_eff('str_h2_pem',t,n)$(year(t) ge 2025 and year(t) le 2050) = 0.85;
str_eff('str_h2_pem',t,n)$(year(t) ge 2050) = 0.90;
str_eff('str_h2_soec',t,n)$(year(t) le 2025) = 0.75;
str_eff('str_h2_soec',t,n)$(year(t) ge 2025 and year(t) le 2050) = 0.85;
str_eff('str_h2_soec',t,n)$(year(t) ge 2050) = 0.90;

*------------------------------------------------------------------------
$elseif %phase%=='compute_data'

set j_curt(j) / elwindon, elwindoff, elpv, elcsp /;

delta_en(jreal_stor,t,n) = depreciation_rate(jreal_stor);
oem(jreal_stor,t,n) = 0;
oem('str_h2_pem',t,n) = str_cost_h2;
oem('str_h2_soec',t,n) = str_cost_h2;
mu(jel_stor,t,n) = 5000;

*-----------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable Q_EN_BC(j_curt,t,n) 'Electricity generation before curtailment from VRE technologies [TWh]';
loadvarbnd(Q_EN_BC,'(j_curt,t,n)',1e-5,0,+inf);

variable Q_EN_C(j_curt,t,n) 'Curtailed electricity from VRE technologies [TWh]';
loadvarbnd(Q_EN_C,'(j_curt,t,n)',1e-5,0,+inf);
Q_EN_C.l(j_curt,t,n)$(Q_EN_C.l(j_curt,t,n) eq 0) = 1e-8;
Q_EN_C.fx(j_curt,t,n)$(year(t) le 2015) = 1e-8;

positive variable Q_EN_STR(j_curt,j_stor,t,n) 'Electricity stored from VRE by storage technology';
loadvarbnd(Q_EN_STR,'(j_curt,j_stor,t,n)',1e-5,0,+inf);

positive variable SHARE_EL_BC_VRE(t,n) 'Total share of VRE technologies before curtailment over el';
loadvarbnd(SHARE_EL_BC_VRE,'(t,n)',1e-5,0,1);

K_EN.fx(jreal_stor,t,n)$((not tfix(t)) and (tfirst(t))) = 1e-8;

MCOST_INV.fx(jreal_stor,t,n)$(year(t) = 2005 and str_cost_2005(jreal_stor)) = str_cost_2005(jreal_stor);
MCOST_INV.fx(jreal_stor,t,n)$(year(t) > 2005 and str_cost_2005(jreal_stor)) = str_cost_2005(jreal_stor) * ((year(t) - 2005)**str_costred(jreal_stor,t,n));

*------------------------------------------------------------------------
$elseif %phase%=='eql'

eqshare_el_bc_vre_%clt%
eqq_en_c_%clt%
eqq_en_curt%clt%
eqq_en_str%clt%
eqq_en_c_str%clt%
eq_str_h2_pem_cost_%clt%
eq_str_h2_soec_cost_%clt%

*------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Total VRE share before curtailment
eqshare_el_bc_vre_%clt%(t,n)$(mapn_th('%clt%'))..
    SHARE_EL_BC_VRE(t,n) =e= sum(j_curt,Q_EN_BC(j_curt,t,n)) / Q_EN.l('el',t,n);

* Curtailed electricity
eqq_en_c_%clt%(j_curt,t,n)$(mapn_th('%clt%') and year(t) ge 2020)..
    Q_EN_C(j_curt,t,n) =e= Q_EN_BC(j_curt,t,n) * curt_coeff(n) * SHARE_EL_BC_VRE(t,n)**3;

* Q_EN decomposition with curtailment: Before curtailment - curtailed + restored from storage
eqq_en_curt%clt%(j_curt,t,n)$(mapn_th('%clt%'))..
    Q_EN(j_curt,t,n) =e= Q_EN_BC(j_curt,t,n) - Q_EN_C(j_curt,t,n) + 
                         sum(j_stor, Q_EN_STR(j_curt,j_stor,t,n))
;

* Constraint on restored electricity 
eqq_en_c_str%clt%(curt_type,j_curt,t,n)$(mapn_th('%clt%'))..
    sum(j_stor$map_stor_curt(j_stor,curt_type), Q_EN_STR(j_curt,j_stor,t,n) / str_eff(j_stor,t,n)) =l= curt_share(curt_type) * Q_EN_C(j_curt,t,n);

* Restored electricity from storage technologies
eqq_en_str%clt%(j_stor,t,n)$(mapn_th('%clt%'))..
    Q_EN(j_stor,t,n) =e= sum(j_curt, Q_EN_STR(j_curt,j_stor,t,n));

* Cost of hydrogen storage
eq_str_h2_pem_cost_%clt%(t,n)$(mapn_th('%clt%'))..
   MCOST_INV('str_h2_pem',t,n) =e= MCOST_INV('fuelcell',t,n) * 1e-3;

* Cost of hydrogen storage
eq_str_h2_soec_cost_%clt%(t,n)$(mapn_th('%clt%'))..
   MCOST_INV('str_h2_soec',t,n) =e= MCOST_INV('fuelcell',t,n) * 1e-3;

*------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(Q_EN_BC,'(j_curt,t,n)')
tfixvar(Q_EN_C,'(j_curt,t,n)')
tfixvar(Q_EN_STR,'(j_curt,j_stor,t,n)')
tfixvar(SHARE_EL_BC_VRE,'(t,n)')

*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

j_curt
j_stor

Q_EN_C
SHARE_EL_BC_VRE
Q_EN_BC
Q_EN_STR

curt_coeff
curt_type
str_eff

$endif
