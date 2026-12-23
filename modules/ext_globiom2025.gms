*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/ext_globiom2025.gms
* GLOBIOM interface (update 2025)
*
* Soft link between GLOBIOM and WITCH
* - Biomass supply curves
* - CO2 emissions from AFOLU
* - N2O and CH4 emissions from AFOLU
* Usage:
* - lubaseline = ssp1-lussp1, ssp2-lussp2, ssp3-lussp3
* - globion_emi_eq: if set (endogenize GLOBIOM emissions in the optimization problem)
*                   if not set (compute GLOBIOM emissions after optimization)
*                    When enabled, GLOBIOM emissions are included in the model equations
*                    and optimized. When disabled, they are computed ex-post based on
*                    the optimized biomass production.
*                    Additionally, when enabled, a penalty term OBJ_GB_LUT is added to
*                    the objective function.
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

$setglobal lubaseline ssp2_lussp2
$if %baseline%=='ssp1' $setglobal lubaseline ssp1_lussp1
$if %baseline%=='ssp3' $setglobal lubaseline ssp3_lussp3
$if %baseline%=='ssp4' $setglobal lubaseline ssp4_lussp4
$if %baseline%=='ssp5' $setglobal lubaseline ssp5_lussp5

$setglobal landuse_model 'globiom2025'

$setglobal gbdir '%gams.scrdir%'
$if set debug $setglobal gbdir '%resdir%'

$elseif %phase%=='sets'

set conf 'model configuration'/
'lubaseline'.'%lubaseline%'
'landuse_model'.'%landuse_model%'
/;

set wbio_class 'woody biomass price class' /wbp1*wbp7/;

set e 'Emissions-related entities' /

  co2_afolu_gb      # Emissions|CO2|AFOLU (GLOBIOM)
  co2_afolu_gb_pos  # Emissions|CO2|AFOLU|Agriculture|Positive (GLOBIOM)
  co2_afolu_gb_neg  # Emissions|CO2|AFOLU|Agriculture|Negative (GLOBIOM)
  co2_afolu_agr     # Emissions|CO2|AFOLU|Agriculture
  co2_afolu_agr_crp # Emissions|CO2|AFOLU|Agriculture|Soil Carbon|Cropland
  co2_afolu_agr_pas # Emissions|CO2|AFOLU|Agriculture|Soil Carbon|Pasture
  co2_afolu_agr_sil # Emissions|CO2|AFOLU|Agriculture|Silvopasture
  co2_afolu_agr_bch # Emissions|CO2|AFOLU|Agriculture|Biochar
  co2_afolu_aff     # Emissions|CO2|AFOLU|Afforestation
  co2_afolu_def     # Emissions|CO2|AFOLU|Deforestation
  co2_afolu_fmg     # Emissions|CO2|AFOLU|Forest Management
  co2_afolu_olu     # Emissions|CO2|AFOLU|Other LUC
  co2_afolu_oth     # Emissions|CO2|AFOLU|Other"

  ch4_afolu_gb      # Emissions|CH4|AFOLU (GLOBIOM)
  ch4_agr_rice      # Emissions|CH4|AFOLU|Agriculture|Rice
  ch4_agr_manu      # Emissions|CH4|AFOLU|Agriculture|Livestock|Manure Management
  ch4_agr_entf      # Emissions|CH4|AFOLU|Agriculture|Livestock|Enteric Fermentation
  ch4_bio           # Emissions|CH4|AFOLU|Biomass Burning
  ch4_lnd_gbrn      # Emissions|CH4|AFOLU|Land|Grassland Burning

  n2o_afolu_gb      # Emissions|N2O|AFOLU (GLOBIOM)
  n2o_agr_manu      # Emissions|N2O|AFOLU|Agriculture|Livestock|Manure Management
  n2o_agr_soil      # Emissions|N2O|AFOLU|Agriculture|Managed Soils
  n2o_bio           # Emissions|N2O|AFOLU|Biomass Burning
  n2o_lnd_gbrn      # Emissions|N2O|AFOLU|Land|Grassland Burning

  cdr_lu_gb         # Carbon Removal|Land Use (GLOBIOM)
  cdr_lu_agf        # Carbon Removal|Land Use|Agroforestry
  cdr_lu_bch        # Carbon Removal|Land Use|Biochar
  cdr_lu_fmg        # Carbon Removal|Land Use|Forest Management
  cdr_lu_raf        # Carbon Removal|Land Use|Re/Afforestation
  cdr_lu_olu        # Carbon Removal|Land Use|Other LUC
  cdr_lu_oth        # Carbon Removal|Land Use|Other
  cdr_lu_scm_crp    # Carbon Removal|Land Use|Soil Carbon Management|Cropland
  cdr_lu_scm_grs    # Carbon Removal|Land Use|Soil Carbon Management|Grassland

/;

* GLOBIOM AFOLU sectors accounting is done offline
set map_e(e,ee) 'Relationships between Sectoral Emissions' /
    co2_afolu.co2_afolu_gb
    ch4_afolu.ch4_afolu_gb
    n2o_afolu.n2o_afolu_gb
/;

set e_gb(e) 'Emissions from GLOBIOM' /
  
  co2_afolu_gb
  co2_afolu_gb_pos
  co2_afolu_gb_neg

  co2_afolu_agr_crp
  co2_afolu_agr_pas
  co2_afolu_agr_sil
  co2_afolu_agr_bch
  co2_afolu_aff
  co2_afolu_def
  co2_afolu_fmg
  co2_afolu_olu
  co2_afolu_oth

  ch4_afolu_gb
  ch4_agr_rice
  ch4_agr_manu
  ch4_agr_entf
  ch4_bio
  ch4_lnd_gbrn

  n2o_afolu_gb
  n2o_agr_manu
  n2o_agr_soil
  n2o_bio
  n2o_lnd_gbrn

  cdr_lu_agf
  cdr_lu_bch
  cdr_lu_fmg
  cdr_lu_raf
  cdr_lu_olu
  cdr_lu_oth
  cdr_lu_scm_crp
  cdr_lu_scm_grs
/;

set e_gb_eq(e_gb) 'Endogenous emissions from GLOBIOM' /
  co2_afolu_gb
  ch4_afolu_gb
  n2o_afolu_gb
/;

set e_gb_co2(e_gb) 'CO2 associated emissions from GLOBIOM'/
  co2_afolu_gb
  co2_afolu_gb_pos
  co2_afolu_gb_neg

  co2_afolu_agr_crp
  co2_afolu_agr_pas
  co2_afolu_agr_sil
  co2_afolu_agr_bch
  co2_afolu_aff
  co2_afolu_def
  co2_afolu_fmg
  co2_afolu_olu
  co2_afolu_oth
/;

set e_gb_ch4(e_gb) 'CH4 associated emissions from GLOBIOM'/
  ch4_afolu_gb
  ch4_agr_rice
  ch4_agr_manu
  ch4_agr_entf
  ch4_bio
  ch4_lnd_gbrn
/;

set e_gb_n2o(e_gb) 'N2O associated emissions from GLOBIOM'/
  n2o_afolu_gb
  n2o_agr_manu
  n2o_agr_soil
  n2o_bio
  n2o_lnd_gbrn
/;

set e_gb_cdr(e_gb) 'CDR associated emissions from GLOBIOM'/
  cdr_lu_agf
  cdr_lu_bch
  cdr_lu_fmg
  cdr_lu_raf
  cdr_lu_olu
  cdr_lu_oth
  cdr_lu_scm_crp
  cdr_lu_scm_grs
/;

set sys 'Emission inventory categories requiring adjustments' /
co2_afolu_gb
/
;
*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_globiom2025'

* Biomass prices
parameter biomass_price(wbio_class,t) 'Biomass price [T$/TWh] - GLOBIOM';
$loaddc biomass_price

* GLOBIOM historical emissions
parameter q_emi_valid_globiom_co2(*,e_gb,t,n);
parameter q_emi_valid_globiom_ch4(*,e_gb,t,n);
parameter q_emi_valid_globiom_n2o(*,e_gb,t,n);
parameter q_emi_valid_globiom_cdr(*,e_gb,t,n);
$loaddc q_emi_valid_globiom_co2
$loaddc q_emi_valid_globiom_ch4 
$loaddc q_emi_valid_globiom_n2o
$loaddc q_emi_valid_globiom_cdr
$gdxin

* OSCAR historical data for validation
$gdxin '%datapath%data_validation'
parameter q_emi_valid_co2_afolu(*,t,n) 'Historical AFOLU emissions [Gt C/year]'
$loaddc q_emi_valid_co2_afolu=q_emi_valid_oscar
$gdxin

** GLOBIOM parameters
parameter biomass_max(wbio_class,t,n) 'Max biomass production per class - GLOBIOM [Twh/yr]';
parameter qemi_gb(e_gb,wbio_class,t,n) 'Emission - GLOBIOM [GtCeq/yr]';
parameter avoided_co2_afolu_def(wbio_class,t,n) 'Avoided Deforestation - GLOBIOM [GtCeq/yr]';

* Keep track of the price of CO2 land-use emissions in the previous iteration 
* to avoid successive GLOBIOM calls with the same tax
parameter cluprice_iter(siter,t,n);
cluprice_iter(siter,t,n) = 0;

*--------------------------------------------------------------------------------
$elseif %phase%=='vars'

* Quantity of biomass
positive variable Q_BIO(wbio_class,t,n) 'Biomass production per class of biomass price [Twh]';
loadvarbnd(Q_BIO,'(wbio_class,t,n)',1,0,+inf);
Q_BIO.lo(wbio_class,t,n) = 0;

* Maximum biomass production
positive variable Q_BIO_UP(wbio_class,t,n) 'Maximum Biomass production per class of biomass price [Twh]';
loadvarbnd(Q_BIO_UP,'(wbio_class,t,n)',1,0,+inf);

* Historical emissions
Q_EMI.fx(e_gb,t,n)$(not tfix(t) and year(t) le 2020 and e_gb_co2(e_gb)) = q_emi_valid_globiom_co2('%lubaseline%',e_gb,t,n);
Q_EMI.fx("co2_afolu_agr_crp",t,n)$(not tfix(t) and year(t) le 2020) = 0;
Q_EMI.fx("co2_afolu_agr_pas",t,n)$(not tfix(t) and year(t) le 2020) = 0;
Q_EMI.fx("co2_afolu_agr_sil",t,n)$(not tfix(t) and year(t) le 2020) = 0;
Q_EMI.fx("co2_afolu_agr_bch",t,n)$(not tfix(t) and year(t) le 2020) = 0;
Q_EMI.fx(e_gb,t,n)$(not tfix(t) and year(t) le 2020 and e_gb_ch4(e_gb)) = q_emi_valid_globiom_ch4('%lubaseline%',e_gb,t,n);
Q_EMI.fx(e_gb,t,n)$(not tfix(t) and year(t) le 2020 and e_gb_n2o(e_gb)) = q_emi_valid_globiom_n2o('%lubaseline%',e_gb,t,n);
Q_EMI.fx(e_gb,t,n)$(not tfix(t) and year(t) le 2020 and e_gb_cdr(e_gb)) = q_emi_valid_globiom_cdr('%lubaseline%',e_gb,t,n);

# Ensuring that the historical emissions are matching historical data OSCAR
# for some key countries
emi_sys('co2_afolu_gb',t,n)$(not tfix(t) and year(t) le 2020) = 1;
emi_sys('co2_afolu_gb',t,n)$(not tfix(t) and year(t) le 2020 and
                (is_brazil(n) or is_ssa(n) or is_oceania(n))) = 
    q_emi_valid_co2_afolu('co2_afolu',t,n) /
    q_emi_valid_globiom_co2('%lubaseline%','co2_afolu_gb',t,n);

emi_sys('co2_afolu_gb',t,n)$(not tfix(t) and year(t) gt 2020) = valuein(2020,emi_sys('co2_afolu_gb',tt,n));

# Deactivate coefficient use for new LUT
*emi_sys('co2_afolu_gb',t,n)$(not tfix(t))=1;

* Ensure Q_EMI_ABAT is fixed
Q_EMI_ABAT.fx(e_gb,t,n) = 0;

Q_EMI.fx(e_gb,t,n)$(not tfix(t) and year(t) le 2020 and e_gb_co2(e_gb)) = Q_EMI.lo(e_gb,t,n) * emi_sys('co2_afolu_gb',t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve_extcall'

* Call GLOBIOM if cluprice has changed since last iteration
if( (ord(siter) eq 1) or 
    (sum((t,n), abs(cluprice(t,n)-sum(ssiter$(ord(ssiter) eq (ord(siter)-1)),cluprice_iter(ssiter,t,n)))) gt 1e-3), 

put_utility 'gdxout' / '%gbdir%cluprice.gdx' ;
execute_unload cluprice, emi_sys, Q_BIO, ctax;

put_utility 'log' / '-> Call GLOBIOM';

execute 'Rscript "tools/globiom/globiom2025.R" -s %lubaseline% -d "%datapath%" -i "%gbdir%cluprice.gdx" -o "%gbdir%globiom.gdx"';

abort$(errorlevel <> 0) "Error calling GLOBIOM (is R.exe in your PATH?) - use flag --debug=1 for more information.";

put_utility 'gdxin' / '%gbdir%globiom.gdx' ;
execute_load
biomass_max
qemi_gb
avoided_co2_afolu_def
;

* Update variable bounds
Q_BIO.up(wbio_class,t,n)$(not tfix(t) and year(t) gt 2020) = biomass_max(wbio_class,t,n);
* Calibration years are using cheap biomass.
Q_BIO.up('wbp1',t,n)$(not tfix(t) and year(t) le 2020) = 1e6;
* Use 2030 biomass max for non-wbp1 biomass prices in 2025 (as not informed in GLOBIOM LUT)
Q_BIO.up(wbio_class,t,n)$(not tfix(t) and year(t) eq 2025 and not sameas(wbio_class,'wbp1')) = valuein(2030, biomass_max(wbio_class,tt,n));
* Store biomass upper bounds for GLOBIOM reporting
Q_BIO_UP.l(wbio_class,t,n)$(not tfix(t)) = Q_BIO.up(wbio_class,t,n);
);

$ifthen.gce not set globion_emi_eq

* AFOLU sectoral emissions and removals
Q_EMI.fx(e_gb,t,n)$(e_gb_eq(e_gb) and (year(t) gt 2020) and (not tfix(t))) = 
  (emi_sys('co2_afolu_gb',t,n)$(e_gb_co2(e_gb)) + 1$(not e_gb_co2(e_gb))) *
  (qemi_gb(e_gb,'wbp1',t,n) + 
    sum(wbio_class$(not sameas(wbio_class,'wbp1') and abs(Q_BIO_UP.l(wbio_class,t,n)) > 1e-7), 
      qemi_gb(e_gb,wbio_class,t,n) * Q_BIO.l(wbio_class,t,n) / Q_BIO_UP.l(wbio_class,t,n)
       )
  );

$endif.gce

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqq_pes_biomass_%clt%
$if set globion_emi_eq eq_qemi_gb_%clt%
$if set globion_emi_eq eq_obj_gb_%clt%
eqcost_pes_biomass_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* QUANTITIES

* Quantity of woody biomass is limited by the potential
eqq_pes_biomass_%clt%(t,n)$(mapn_th('%clt%'))..
  Q_FUEL('biomass',t,n) =e= sum(wbio_class, Q_BIO(wbio_class,t,n));

$ifthen.gce set globion_emi_eq
* Compute emissions from biomass production based on the globiom LUT
eq_qemi_gb_%clt%(t,n,e_gb_eq)$(mapn_th('%clt%') and (year(t) gt 2020) and (not tfix(t)))..
  Q_EMI(e_gb_eq,t,n) =e= 
  (emi_sys('co2_afolu_gb',t,n)$(e_gb_co2(e_gb)) + 1$(not e_gb_co2(e_gb))) *
  (
    qemi_gb(e_gb_eq,'wbp1',t,n) + 
    sum(wbio_class$(not sameas(wbio_class,'wbp1') and abs(Q_BIO_UP.l(wbio_class,t,n)) > 1e-7), 
    qemi_gb(e_gb_eq,wbio_class,t,n) * Q_BIO(wbio_class,t,n) / Q_BIO_UP.l(wbio_class,t,n)
  ));

* Objective function
eq_obj_gb_%clt%$(t,n)$(mapn_th('%clt%'))..
  OBJ_GB_LUT(t,n) =e= sum(wbio_class, biomass_price(wbio_class,t)**3 * Q_BIO(wbio_class,t,n));

$endif.gce

* COST_Y

* Cost of all woody biomass produced for advanced biofuels and woody biomass
eqcost_pes_biomass_%clt%(t,n)$(mapn_th('%clt%'))..
  COST_FUEL('biomass',t,n) =e= sum(wbio_class, biomass_price(wbio_class,t) * Q_BIO(wbio_class,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='after_solve'

* AFOLU sectoral emissions and removals
Q_EMI.l(e_gb,t,n)$(not tfix(t) and year(t) > 2020 and not e_gb_eq(e_gb)) = 
  (emi_sys('co2_afolu_gb',t,n)$(e_gb_co2(e_gb)) + 1$(not e_gb_co2(e_gb))) *  
   (qemi_gb(e_gb,'wbp1',t,n) + 
    sum(wbio_class$(not sameas(wbio_class,'wbp1') and abs(Q_BIO_UP.l(wbio_class,t,n)) > 1e-7), 
      qemi_gb(e_gb,wbio_class,t,n) * Q_BIO.l(wbio_class,t,n) / Q_BIO_UP.l(wbio_class,t,n)
       )
    );

* Compute total emissions from agriculture
Q_EMI.l('co2_afolu_agr',t,n)$(not tfix(t)) =
    Q_EMI.l('co2_afolu_agr_crp',t,n) + 
    Q_EMI.l('co2_afolu_agr_pas',t,n) + 
    Q_EMI.l('co2_afolu_agr_sil',t,n) + 
    Q_EMI.l('co2_afolu_agr_bch',t,n);

* Compute total carbon removal from land use
Q_EMI.l('cdr_lu_gb',t,n)$(not tfix(t)) =
    Q_EMI.l('cdr_lu_agf',t,n) + 
    Q_EMI.l('cdr_lu_bch',t,n) + 
    Q_EMI.l('cdr_lu_fmg',t,n) + 
    Q_EMI.l('cdr_lu_raf',t,n) +
    Q_EMI.l('cdr_lu_olu',t,n) + 
    Q_EMI.l('cdr_lu_oth',t,n) + 
    Q_EMI.l('cdr_lu_scm_crp',t,n) + 
    Q_EMI.l('cdr_lu_scm_grs',t,n);

* REDD+ avoided deforestation
* We assume 100% avoided deforestation is coming from REDD+ program 
Q_EMI.l('redd',t,n)$(not tfix(t)) = (
    avoided_co2_afolu_def('wbp1',t,n) + 
    sum(wbio_class$(not sameas(wbio_class,'wbp1') and abs(Q_BIO_UP.l(wbio_class,t,n)) > 1e-7), 
      avoided_co2_afolu_def(wbio_class,t,n) * Q_BIO.l(wbio_class,t,n) / Q_BIO_UP.l(wbio_class,t,n)
       )
    );

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(Q_BIO,'(wbio_class,t,n)')
tfixvar(Q_BIO_UP,'(wbio_class,t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
wbio_class

* Parameters
avoided_co2_afolu_def
qemi_gb
biomass_max

* Variables
Q_BIO
Q_BIO_UP

$endif
