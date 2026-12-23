*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/pol_current.gms
* Policy file for current policy, already in place [former pol_current]
*
* activate curpol constraints: --pol_current=1
* keep curpol efforts over the century:
*            --current_keep_effort=1
*     or     --pol_current=keep_effort
*
* requires regions: canada, china for the optional features
* assumes tfix >= 4
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

set conf 'model configuration'/ 
'pol_current'.'YES' 
/; 

*Default options
$setglobal current_constraint
$if not set tfix $setglobal tfix 4
$if not set fixgdx $setglobal fixgdx results_%baseline%_bau
$if not set baugdx $setglobal baugdx results_%baseline%_bau
$if not set startgdx $setglobal startgdx results_%baseline%_bau

$if %pol_current%=='keep_effort' $setglobal current_keep_effort

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

set biofuel(fuel) / trbiofuel, advbiofuel /;
set transpjfed(jfed) / trad_cars_new, trad_stfr_new, trad_cars_old, trad_stfr_old/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin ' %datapath%data_pol_current.gdx'

parameter current_capa(*,t,n) 'Current Policies - Capacity targets per technology [TW]';
parameter current_capa_info(*,t,n);
parameter current_emi(*,t,n) 'Current Policies - Emissions';
parameter current_emi_info(*,t,n);
parameter current_emi_chng(*,t,n) 'Current Policies - Emissions change';
parameter current_intensity(*,t,n) 'Current Policies - Intensity ';
parameter current_intensity_info(*,t,n);
parameter current_intensity_chg(*,t,n) 'Current Policies - Intensity change';
parameter current_pes(*,t,n) 'Current Policies - Primary Energy Consumption';
parameter current_pes_info(*,t,n);
parameter current_pes_chg(*,t,n) 'Current Policies - Primary Energy Consumption change';
parameter current_share(*,t,n) 'Current Policies - Renewables share according different sectors';
parameter current_ctax(n) 'Current Policies - carbon tax';
parameter current_clutax(n) 'Current Policies - land-use carbon tax';

$loaddc current_capa current_capa_info 
$loaddc current_emi current_emi_info current_emi_chng 
$loaddc current_intensity current_intensity_info current_intensity_chg
$loaddc current_pes current_pes_info current_pes_chg 
$loaddc current_share
$loaddc current_ctax current_clutax

$gdxin

$ifthen.w34 %n%==witch34
current_emi('ghg_exclu',t,'irl') = 0;
current_share('s_transd',t,n) = 0;
current_pes('frg','6','canada') = 0;
current_pes('ldv','8','easteu') = 0;
current_pes('ldv',t,'swe') = 0;
current_pes('ldv',t,'usa') = 0;
current_share('s_transd',t,'mena') = 0;
current_share('s_nrg_cons',t,'mena') = 0;
$endif.w34

* Extrapolation
parameter current_ctax_gr(n) 'Current Policies - Extrapolation tax growth rate [%/yr]';
current_ctax_gr(n) = 0.4;
current_ctax_gr(n)$oecd(n) = 0.8;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

* BAU data
variable BAU_Q_FUEL(fuel,t,n);
execute_load '%baugdx%', BAU_Q_FUEL=Q_FUEL;

variable BAU_BUNK_FUEL(jbunk,fuel,t,n);
execute_load '%baugdx%', BAU_BUNK_FUEL=BUNK_FUEL;

variable BAU_Q_OUT(fuel,t,n);
execute_load '%baugdx%', BAU_Q_OUT=Q_OUT;

variable BAU_Q_EN(j,t,n);
execute_load '%baugdx%', BAU_Q_EN=Q_EN;

variable BAU_IEN(jinv,t,n);
execute_load '%baugdx%', BAU_IEN=I_EN;

variable BAU_KEN(jreal,t,n);
execute_load '%baugdx%', BAU_KEN=K_EN;

variable BAU_MCOSTINV(jreal,t,n);
execute_load '%baugdx%', BAU_MCOSTINV=MCOST_INV;

*-------------------------------------------------------------------------------
$elseif %phase%=='policy'


$ifthen.x set current_constraint

* current_capa
* hydro
loop((tm1,t,n)$(pre(tm1,t) and (current_capa('hydro',t,n) gt 0) and (not tfix(t))),
I_EN.fx('elhydro_new',tm1,n) = max(I_EN.lo('elhydro_new',tm1,n),
   # Capacity minimum
   (current_capa('hydro',t,n) + (1-current_capa_info('hydro',t,n)) * (BAU_KEN.l('elhydro_new',t,n)+BAU_KEN.l('elhydro_old',t,n)) -
   ((BAU_KEN.l('elhydro_new',tm1,n)+BAU_KEN.l('elhydro_old',tm1,n))*(1-delta_en('elhydro_new',tm1,n))**tlen(tm1)))*
   MCOST_INV.l('elhydro_new',tm1,n)/tlen(tm1)
););

* current_capa
* nuclear
K_EN.lo('elnuclear_new',t,n)$((current_capa('nuclear',t,n) gt 0) and (not tfix(t))) = 
    current_capa('nuclear',t,n) + (1-current_capa_info('nuclear',t,n)) * (BAU_KEN.l('elnuclear_new',t,n)) - BAU_KEN.l('elnuclear_old',t,n);
K_EN.up('elnuclear_new',t,n)$((current_capa('nuclear',t,n) gt 0) and (not tfix(t))) = +inf;

* current_capa
* wind
K_EN.lo('elwindoff',t,n)$(current_capa('windoff',t,n) and (not tfix(t)) and year(t) gt 2025) = current_capa('windoff',t,n) +
                                                                    (1 - current_capa_info('windoff',t,n)) * BAU_KEN.l('elwindoff',t,n);

* current_capa
* solar
K_EN.lo('elpv',t,n)$(current_capa('elpv',t,n) and (not tfix(t)) and year(t) gt 2025) = current_capa('elpv',t,n) + (1-current_capa_info('elpv',t,n)) * BAU_KEN.l('elpv',t,n);
K_EN.lo('elcsp',t,n)$(current_capa('elcsp',t,n) and (not tfix(t)) and year(t) gt 2025) = current_capa('elcsp',t,n) + (1-current_capa_info('elcsp',t,n)) * BAU_KEN.l('elcsp',t,n);

* Emissions target in Europe # 2a-EUR-GEN-GHG-30
Q_EMI.up('kghg',t,n)$(current_emi('kghg',t,n) and not tfix(t)) = current_emi('kghg',t,n) / current_emi_info('kghg',t,n);

* Upper bound on fgases emissions in EUROPE #9a-CAN-GEN-FGAS-36
Q_EMI.up('f-gases',t,n)$(current_emi_chng('fgases_2015',t,n) > 0 and not tfix(t)) =
      (1 - current_emi_chng('fgases_2015',t,n)) * valuein(2015, BAU_Q_EMI.l('f-gases',tt,n));

* No investment in coal plants after 2020 in Canada #1b-CAN-ENE-CPO-30
I_EN.up('elpc_ccs',t,'canada')$(year(t) gt 2020) = I_EN.lo('elpc_ccs',t,'canada');
I_EN.up('elcigcc',t,'canada')$(year(t) gt 2020) = I_EN.lo('elcigcc',t,'canada');

I_EN.up('elpc_new',t,'canada')$(year(t) gt 2020) = I_EN.lo('elpc_new',t,'canada');
I_EN.up('elpc_oxy',t,'canada')$(year(t) gt 2020) = I_EN.lo('elpc_oxy',t,'canada');

* Upper bound on hfc emissions in Canada #9a-CAN-GEN-FGAS-36
Q_EMI.up('hfc',t,n)$(current_emi('hfc',t,n) > 0 and not tfix(t)) = current_emi('hfc',t,n) / current_emi_info('hfc',t,n);

*10a-CAN-GEN-EFF-30	GHG emissions reduction	30 Mt CO2e reduction	Baseline	2030	GHG emissions reduction	30 MtCO2e
Q_EMI.up('kghg',t,n)$(current_emi('kghg_bau',t,n) > 0 and not tfix(t)) = 
        (valuein(2030, BAU_Q_EMI.l('kghg',tt,n) - current_emi('kghg_bau',tt,n))) * current_emi_info('kghg_bau',t,n) +
        (1 - current_emi_info('kghg_bau',t,n)) * valuein(2030, BAU_Q_EMI.l('kghg',tt,n));

* Upper bound on CH4 emissions in Canada #12a-CAN-ENE-GHG-30
Q_EMI.up('ch4',t,n)$(current_emi_chng('ch4_2015',t,n) > 0 and not tfix(t)) =
      (1 - current_emi_chng('ch4_2015',t,n) * 0.5) * valuein(2015, BAU_Q_EMI.l('ch4',tt,n));
ABAT_FRAC.up('ch4_gas',t,n)$(year(t) le 2035 and current_emi_chng('ch4_2015',t,n) > 0 and not tfix(t)) = 1;

* Upper bound on CH4 emissions in Mexico #2a-MEX-GEN-CH4-30
Q_EMI.up('ch4',t,n)$(current_emi_chng('ch4_2020',t,n) > 0 and not tfix(t)) =
      (1 - current_emi_chng('ch4_2020',t,n) * 0.5) * valuein(2020, BAU_Q_EMI.l('ch4',tt,n));
ABAT_FRAC.up('ch4_gas',t,n)$(year(t) le 2035 and current_emi_chng('ch4_2020',t,n) > 0 and not tfix(t)) = 1;

$endif.x

* Emissions cannot go above some BAU emissions
$ifthen.cc set current_keep_effort

Q_EMI.up('kghg',t,n)$(not tfix(t)) = min(BAU_Q_EMI.l('kghg',t,n), Q_EMI.up('kghg',t,n));
Q_EMI.up('co2_ffi',t,n)$(not tfix(t)) = BAU_Q_EMI.l('co2_ffi',t,n);
Q_EMI.up('ch4',t,n)$(not tfix(t)) = BAU_Q_EMI.l('ch4',t,n);
Q_EMI.up('n2o',t,n)$(not tfix(t) and not tlast(t)) = BAU_Q_EMI.l('n2o',t,n);

$endif.cc 

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

$ifthen.x set current_constraint

eq_current_capa_biomass_%clt%
eq_current_capa_solar_%clt%
eq_current_capa_wind_%clt%

eq_current_share_tpes_%clt%
eq_current_share_tpes_nuk_%clt%
eq_current_share_cons_%clt%
eq_current_share_transd_%clt%
eq_current_share_pg_%clt%
eq_current_share_pg_nuk_%clt%

eq_current_intensity_nrg_2005_%clt%
eq_current_intensity_nrg_2010_%clt%
eq_current_intensity_nrg_2015_%clt%
eq_current_intensity_nrg_2020_%clt%

eq_current_emi_hfc_2010_%clt%

eq_current_pes_all_%clt%

$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

$ifthen.x set current_constraint

* Capacity targets - biomass
eq_current_capa_biomass_%clt%(t,n)$(mapn_th('%clt%') and (current_capa('biomass',t,n) gt 0))..
    K_EN('elpb_old',t,n) + K_EN('elpb_new',t,n) =g= 
    current_capa('biomass',t,n) + (1-current_capa_info('biomass',t,n)) * (BAU_KEN.l('elpb_old',t,n) + BAU_KEN.l('elpb_new',t,n));

* Capacity targets - solar
eq_current_capa_solar_%clt%(t,n)$(mapn_th('%clt%') and (current_capa('solar',t,n) gt 0) and year(t) gt 2025)..
    K_EN('elpv',t,n) + K_EN('elcsp',t,n) =g= 
    current_capa('solar',t,n) + (1-current_capa_info('solar',t,n)) * 
                (BAU_KEN.l('elpv',t,n)+BAU_KEN.l('elcsp',t,n));

* Capacity targets - wind
eq_current_capa_wind_%clt%(t,n)$(mapn_th('%clt%') and (current_capa('wind',t,n) gt 0) and year(t) gt 2025)..
    K_EN('elwindon',t,n) + K_EN('elwindoff',t,n) =g= 
    current_capa('wind',t,n) + (1 - current_capa_info('wind',t,n)) * 
                (BAU_KEN.l('elwindoff',t,n) + BAU_KEN.l('elwindon',t,n));

* Renewables - Share in tpes
eq_current_share_tpes_%clt%(t,n)$(mapn_th('%clt%') and current_share('s_tpes',t,n)>0)..
    Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n) + Q_FUEL('biomass',t,n) =g= 
    current_share('s_tpes',t,n) * 
    (sum(f$(not sameas(f,'uranium')), Q_FUEL(f,t,n)) +
            Q_FUEL('uranium',t,n) * csi('uranium','elnuclear_new',t,n) + 
            Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n) + 
            sum(jbunk, BUNK_FUEL(jbunk,'oil',t,n))); 

* Renewables - Share in energy consumption
eq_current_share_cons_%clt%(t,n)$(mapn_th('%clt%') and current_share('s_nrg_cons',t,n)>0)..
     0.8 * sum(jnel_ren,Q_EN(jnel_ren,t,n)) + 
          sum((fuel,transpjfed)$(csi(fuel,transpjfed,t,n) and (sameas(fuel, 'advbiofuel') or 
                              sameas(fuel, 'trbiofuel'))),Q_IN(fuel,transpjfed,t,n)) +
          sum(jel_ren,Q_EN(jel_ren,t,n))
    =g=
     current_share('s_nrg_cons',t,n) * 
     (0.8 * Q_EN('nel',t,n) + Q_EN('pt',t,n) + Q_EN('frt',t,n) + Q_EN('el',t,n));

* Non-fossil - Share in tpes
* 1b-CHN-ENE-REN-25 excluded because of big drop in emissions only in 2025
eq_current_share_tpes_nuk_%clt%(t,n)$(mapn_th('%clt%') and current_share('s_tpes_nuk',t,n)>0 and not sameas(n,'china'))..
    Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n) + Q_FUEL('biomass',t,n) + 
    Q_FUEL('uranium',t,n) * csi('uranium','elnuclear_new',t,n) =g= 
    current_share('s_tpes_nuk',t,n) * (
    sum(f$(not sameas(f,'uranium')), Q_FUEL(f,t,n)) +
            Q_FUEL('uranium',t,n) * csi('uranium','elnuclear_new',t,n) + 
            Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n) + 
            sum(jbunk, BUNK_FUEL(jbunk,'oil',t,n))); 

* Renewables - Share in transport
eq_current_share_transd_%clt%(t,n)$(mapn_th('%clt%') and current_share('s_transd',t,n)>0)..
	sum((biofuel,jfed)$(csi(biofuel,jfed,t,n) and (jveh(jfed) or jfrt(jfed))),Q_IN(biofuel,jfed,t,n))+sum(ices_el,QEL_OUT('edv_old',ices_el,t,n) + QEL_OUT('edv_new',ices_el,t,n))+sum(ices_el,QEL_OUT.l('edv_stfr_old',ices_el,t,n))+sum(ices_el,QEL_OUT.l('edv_stfr_new',ices_el,t,n)) =g=
		current_share('s_transd',t,n) *
	sum((fuel,jfed)$(csi(fuel,jfed,t,n) and (jveh(jfed) or jfrt(jfed))),Q_IN(fuel,jfed,t,n))+sum(ices_el,QEL_OUT('edv_old',ices_el,t,n) + QEL_OUT('edv_new',ices_el,t,n))+sum(ices_el,QEL_OUT.l('edv_stfr_old',ices_el,t,n))+sum(ices_el,QEL_OUT.l('edv_stfr_new',ices_el,t,n)) ;

* Renewables - Share in power generation
eq_current_share_pg_%clt%(t,n)$(mapn_th('%clt%') and current_share('s_pg',t,n)>0)..
    sum(jel_ren(jel),Q_EN(jel,t,n)) =g= current_share('s_pg',t,n) * Q_EN('el',t,n);

*Renewables + Nuclear - Share in power generation
eq_current_share_pg_nuk_%clt%(t,n)$(mapn_th('%clt%') and current_share('s_pg_nuk',t,n)>0)..
    sum(jel_ren(jel),Q_EN(jel,t,n)) + sum(jel_nuclear(jel),Q_EN(jel,t,n)) 
    =g= 
    current_share('s_pg_nuk',t,n) * Q_EN('el',t,n);

*Emissions change - HFC
eq_current_emi_hfc_2010_%clt%(t,n)$(mapn_th('%clt%') and current_emi_chng('hfc_2010',t,n)>0)..
	sum(e$map_e('hfc',e), Q_EMI(e,t,n)) =l= 
	(1-current_emi_chng('hfc_2010',t,n)) * sum((e,tt)$(map_e('hfc',e) and year(tt) eq 2010), Q_EMI(e,tt,n));

*Energy intensity - relative 2005
eq_current_intensity_nrg_2005_%clt%(t,n)$(mapn_th('%clt%') and current_intensity_chg('nrg_2005',t,n)>0)..
    (sum(f, Q_FUEL(f,t,n)) + Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n)) / Q.l('y',t,n) 
    =l=
    (1 - current_intensity_chg('nrg_2005',t,n)) * 
    valuein(2005,(sum(f, Q_FUEL.l(f,tt,n)) + Q_EN.l('elhydro',tt,n) + Q_EN.l('elwind',tt,n) + Q_EN.l('elsolar',tt,n)) / Q.l('y',tt,n))
;

*Energy intensity - relative 2010
eq_current_intensity_nrg_2010_%clt%(t,n)$(mapn_th('%clt%') and current_intensity_chg('nrg_2010',t,n)>0)..
    (sum(f, Q_FUEL(f,t,n)) + Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n)) / Q.l('y',t,n) 
    =l=
    (1 - current_intensity_chg('nrg_2010',t,n)) * 
    valuein(2010,(sum(f, Q_FUEL.l(f,tt,n)) + Q_EN.l('elhydro',tt,n) + Q_EN.l('elwind',tt,n) + Q_EN.l('elsolar',tt,n)) / Q.l('y',tt,n))
;

*Energy intensity - relative 2015
eq_current_intensity_nrg_2015_%clt%(t,n)$(mapn_th('%clt%') and current_intensity_chg('nrg_2015',t,n)>0)..
    (sum(f, Q_FUEL(f,t,n)) + Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n)) / Q.l('y',t,n) 
    =l=
    (1 - current_intensity_chg('nrg_2015',t,n)) * 
    valuein(2015,(sum(f, Q_FUEL.l(f,tt,n)) + Q_EN.l('elhydro',tt,n) + Q_EN.l('elwind',tt,n) + Q_EN.l('elsolar',tt,n)) / Q.l('y',tt,n))
;

*Energy intensity - relative 2020
eq_current_intensity_nrg_2020_%clt%(t,n)$(mapn_th('%clt%') and current_intensity_chg('nrg_2020',t,n)>0)..
    (sum(f, Q_FUEL(f,t,n)) + Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n)) / Q.l('y',t,n) 
    =l=
    (1 - current_intensity_chg('nrg_2020',t,n)) * 
    valuein(2020,(sum(f, Q_FUEL.l(f,tt,n)) + Q_EN.l('elhydro',tt,n) + Q_EN.l('elwind',tt,n) + Q_EN.l('elsolar',tt,n)) / Q.l('y',tt,n))
;

*TPES - all
eq_current_pes_all_%clt%(t,n)$(mapn_th('%clt%') and current_pes('all',t,n)>0).. 
    (sum(f$(not sameas(f,'uranium')), Q_FUEL(f,t,n)) +
            Q_FUEL('uranium',t,n) * csi('uranium','elnuclear_new',t,n) + 
            Q_EN('elhydro',t,n) + Q_EN('elwind',t,n) + Q_EN('elsolar',t,n) + 
            sum(jbunk, BUNK_FUEL(jbunk,'oil',t,n)))
    =l= 
    current_pes('all',t,n) + (1 - current_pes_info('all',t,n)) * 
    (sum(f$(not sameas(f,'uranium')), BAU_Q_FUEL.l(f,t,n)) +
            BAU_Q_FUEL.l('uranium',t,n) * csi('uranium','elnuclear_new',t,n) + 
            BAU_Q_EN.l('elhydro',t,n) + BAU_Q_EN.l('elwind',t,n) + BAU_Q_EN.l('elsolar',t,n) + 
            sum(jbunk, BAU_BUNK_FUEL.l(jbunk,'oil',t,n)));

$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

$ifthen.x set current_constraint

* current_intensity_chg
* CO2/GDP
* co2_2015 [CHN]
* Disabled: it gives a drop in 2025
*Q_EMI.up('co2',t,n)$(current_intensity_chg('co2_2020',t,n) > 0 and (not tfix(t)) and year(t) > 2020) =
*	valuein(2020, Q_EMI.l('co2',tt,n) / Q.l('y',tt,n)) * Q.l('y',t,n) * (1 - current_intensity_chg('co2_2020',t,n));

Q_EMI.up('co2_ffi',t,'china')$(not tfix(t) and year(t) ge 2020 and year(t) le 2050) = 
    valuein(2005, Q_EMI.l('co2_ffi',tt,'china')) * Q.L('y',t,'china') * (1 - 0.45) / valuein(2005,Q.L('y',tt,'china'));

* efficiency coal plant China
csi('coal','elpc_new',t,'china')$(year(t) ge 2020 and csi('coal','elpc_new',t,'china') > 0.38) = 0.38;
csi('coal','elpc_old',t,'china')$(year(t) ge 2020 and csi('coal','elpc_old',t,'china') > 0.4) = 0.4;

$endif.x

$ifthen.cc set current_keep_effort

ctax(e_tax,t,n)$(not tfix(t) and year(t) ge 2025) = 
    max(
        ctax(e_tax,t,n), 
        current_ctax(n) * (1 + current_ctax_gr(n) / 100)**(year(t) - 2025)
    );

* Land-use emission tax is priced same as the energy sectory and capped at 200$ USD2010
cluprice(t,n) = min(ctax('co2_ffi',t,n), cluprice_cap(t,n));
ctax(e_tax_lu,t,n) = cluprice(t,n);

$endif.cc

*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

current_ctax

$endif
