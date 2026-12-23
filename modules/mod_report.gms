*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_report.gms
* Summary report indicators
*-------------------------------------------------------------------------------

$ifthen %phase%=='summary_report'

parameters
  esc(t,n) 'Total energy system expenditure (investment + fuel + operation and maintenance) [T$]'
  esc_j(j,t,n) 'Energy system expenditure per technology (investment + fuel + operation and maintenance) [T$]'
  interest_rate(t,n) 'Interest rate (instantaneous short-term rates)'
  interest_rate30yrs(t,n) 'Interest rate average over 30 years for long-term calculations'
;

esc(t,n) = sum(jinv$(not jveh_inv(jinv) or not jfrt_inv(jinv)), I_EN.l(jinv,t,n))
           + I_EN_GRID.l(t,n)
           + sum(rd, I_RD.l(rd,t,n))*rd_crowd_out
           + sum(jpenalty(j), COST_EN.l(j,t,n))
           + sum(jreal, oem(jreal,t,n)*K_EN.l(jreal,t,n))
           + sum(extract(f), I_OUT.l(f,t,n) + oem_ex(f)*Q_OUT.l(f,t,n))
           + sum(fuel, COST_FUEL.l(fuel,t,n))
           + COST_EMI.l('co2_dac',t,n) 
           + COST_EMI.l('co2_plant_ccs',t,n)
;

esc_j(j,t,n) = sum(jinv$(sameas(j,jinv) and (not jveh_inv(jinv) or not jfrt_inv(jinv))), I_EN.l(jinv,t,n))
           + sum(rd$(sameas(j,rd)), I_RD.l(rd,t,n)) * rd_crowd_out
           + sum(jpenalty(j), COST_EN.l(j,t,n))
           + sum(jreal$(sameas(j,jreal)), oem(jreal,t,n)*K_EN.l(jreal,t,n))
           + sum(jfed$(sameas(j,jfed)), sum(fuel$csi(fuel,jfed,t,n), MCOST_FUEL.l(fuel,t,n)*Q_IN.l(fuel,jfed,t,n)));

interest_rate(t,n)= q0('y',t,n) * (
    alpha('kl',t,n) * (tfpy(t,n) * (K.l('fg',t,n)/q0('k',t,n))**alpha('k',t,n)*(l(t,n)/q0('l',t,n))**alpha('l',t,n))**rho('y',t)+
    alpha('fen',t,n) * (Q.l('fen',t,n)/q0('fen',t,n))**rho('y',t))**(1/rho('y',t)-1)*
    alpha('kl',t,n) * (tfpy(t,n) * (K.l('fg',t,n)/q0('k',t,n))**alpha('k',t,n)*(l(t,n)/q0('l',t,n))**alpha('l',t,n))**(rho('y',t)-1)*
    tfpy(t,n) * alpha('k',t,n) * (K.l('fg',t,n)/q0('k',t,n)) **(alpha('k',t,n)-1)*(l(t,n)/q0('l',t,n)) ** alpha('l',t,n) *
    1 / q0('k',t,n)
$if set solve_damage  / OMEGA.l(t,n)
    - (1 - (1 - delta('fg')) ** tlen(t)) / tlen(t);

interest_rate30yrs(t,n) = prod(tt$((tperiod(tt) ge tperiod(t)) and (tperiod(tt) lt tperiod(t)+6)), (1+interest_rate(tt,n)))**(1/6) - 1;

*-------------------------------------------------------------------------------
set lcost_types / total_inv, lc_capital, lc_oem, lc_fuel, lc_CO2, level_cost, lc_ccs /;

parameter lcost_jel(j,lcost_types,t,n) 'Levelized cost of electricity components for electrical technology j [$/Wh]';

lcost_jel(jel,'total_inv',tfirst,n) = K_EN.l(jel,tfirst,n) * MCOST_INV.l(jel,tfirst,n);

loop((tnofirst(t),tm1)$pre(tm1,t),
  lcost_jel(jel,'total_inv',t,n) =
    ((1 - delta_lcost(jel, t, n)) ** tlen(t)) * lcost_jel(jel, 'total_inv', tm1, n) +
    tlen(t) * cast(I_EN.l(jinv, tm1,n), jinv, jel);
);

*new corrected LCOE definition based on CRF with T derived from delta_en as T=ln(0.1[DELTA10% scrap value])/ln(1-delta_en)
lcost_jel(jel,'lc_capital',t,n) =
        (interest_rate30yrs(t,n)*(1+interest_rate30yrs(t,n))**lifetime(jel,n) / 
            ((1+interest_rate30yrs(t,n))**lifetime(jel,n) -1)) *
        div0(lcost_jel(jel, 'total_inv', t, n), Q_EN.l(jel, t, n));

lcost_jel(jel,'lc_oem',t,n) = div0(
        oem(jel,t,n) * K_EN.l(jel,t,n) + COST_EN.l(jel,t,n)$jpenalty(jel),
        Q_EN.l(jel, t, n));

lcost_jel(jel,'lc_fuel',t,n)$(xiny(jel,jfed)) = div0(
        sum((fuel,jfed)$(sameas(jfed,jel) and csi(fuel,jfed,t,n)), MCOST_FUEL.l(fuel,t,n) * Q_IN.l(fuel, jfed, t, n)),
        Q_EN.l(jel, t, n));

lcost_jel(jel,'lc_CO2',t,n) = 1e-10; # default
lcost_jel(jel,'lc_CO2',t,n)$(xiny(jel,jfed) and (carbonprice(t,n) ne na)) = div0(
        sum((fuel,jfed)$(sameas(jfed,jel) and csi(fuel, jfed, t, n)),
                (emi_st(fuel) * emi_sys('co2_ffi',t,n) - (emi_sys('co2_ffi',t,n) * emi_capt(fuel) * ccs_capture_eff(jfed))$(xiny(jel, jccs))) * Q_IN.l(fuel, jfed, t, n)) * carbonprice(t, n),
        Q_EN.l(jel, t, n));

lcost_jel(jel, 'lc_ccs', t, n)$(xiny(jel, jfed) and xiny(jel, jccs)) = div0(
        MCOST_EMI.l('co2_plant_ccs', t, n) * sum((fuel, jfed)$(sameas(jfed, jel) and csi(fuel, jfed, t, n)),
                Q_IN.l(fuel, jfed, t, n) * emi_sys('co2_ffi',t,n) * emi_capt(fuel) * ccs_capture_eff(jfed)),
        Q_EN.l(jel, t, n));

lcost_jel(jel,'level_cost',t,n) = 1e-8 ;
lcost_jel(jel,'level_cost',t,n)$( (lcost_jel(jel,'lc_capital',t,n) lt 1) and lcost_jel(jel, 'lc_ccs', t, n) lt 1 ) =
                                  lcost_jel(jel, 'lc_capital', t, n) +
                                  lcost_jel(jel, 'lc_oem', t, n) +
                                  lcost_jel(jel, 'lc_fuel', t, n) +
                                  lcost_jel(jel, 'lc_ccs', t, n);

*-------------------------------------------------------------------------------

parameter lcost_elec(t,n) 'Levelized cost of electricity (w/o carbon price) [$/Wh]';
parameter lcost_elec_co2(t,n) 'Levelized cost of electricity (w/ carbon price) [$/Wh]';

lcost_elec(t,n) = div0(
        sum(jel, lcost_jel(jel, 'level_cost', t, n) * Q_EN.l(jel, t, n)),
        sum(jel, Q_EN.l(jel, t, n)));

lcost_elec_co2(t,n)     = div0(
        sum(jel, (lcost_jel(jel, 'level_cost', t, n) + lcost_jel(jel, 'lc_CO2', t, n)) * Q_EN.l(jel, t, n)),
        sum(jel, Q_EN.l(jel, t, n)));

** Auxiliary sets
set jreal_elcoal_ccs(jreal)   /  elpc_ccs, elcigcc, elpc_oxy /; # used for capacity, om cost
set jinv_elcoal_ccs(jinv)     /  elpc_ccs, elcigcc, elpc_oxy /; # used for investment, capacity addition
set jfed_elcoal_ccs(jfed)     /  elpc_ccs, elcigcc, elpc_oxy /; # used for emission, operating expenditure
set jel_elcoal_ccs(jel)       /  elpc_ccs, elcigcc, elpc_oxy /; # used for lcoe

set jreal_elcoal_noccs(jreal) / elpc_old, elpc_new /; # used for capacity, om cost
set jinv_elcoal_noccs(jinv)   /           elpc_new /; # used for investment, capital cost, capacity addition
set jfed_elcoal_noccs(jfed)   / elpc_old, elpc_new /; # used for emission, operating expenditure
set jel_elcoal_noccs(jel)     / elpc_old, elpc_new /; # used for lcoe

*get explicit carbon price 
loop(c_mkt,carbonprice(t,n)$trading_t(c_mkt,t,n) = CPRICE.l(c_mkt,t););
carbonprice(t,n)$(ctax('co2_ffi',t,n)) = ctax('co2_ffi',t,n);

*-------------------------------------------------------------------------------

Parameter lcost_oil(*,t,n) 'Levelized cost of oil';

lcost_oil('total_inv',tfirst,n) = sum(oilg$valid_oilg(oilg),
                                        OILCAP.l(tfirst, n, oilg) * 
                                        COST_OIL.l(tfirst, n, oilg));
loop((tnofirst(t),tm1)$pre(tm1,t),
  lcost_oil('total_inv', t, n) =
                ((1 - delta_oilg) ** tlen(tm1)) * lcost_oil('total_inv', tm1, n) +
                tlen(tm1) * I_OUT.l('oil', tm1, n);
);

lcost_oil('lc_capital',t,n) = div0((interest_rate(t,n) + delta_oilg) * lcost_oil('total_inv',t,n),
                                    Q_OUT.l('oil',t,n)
                                  );

lcost_oil('lc_oem',t,n)  = oem_ex('oil');
lcost_oil('lc_fuel',t,n) = 0;
lcost_oil('lc_css',t,n)  = 0;

lcost_oil('lc_CO2',t,n)$(carbonprice(t,n) ne na) = Q_EMI_OUT.l('oil',t,n) * carbonprice(t,n);

lcost_oil('level_cost',t,n) = lcost_oil('lc_capital', t, n) +
                              lcost_oil('lc_oem', t, n) +
                              lcost_oil('lc_fuel', t, n) +
                              lcost_oil('lc_css', t, n);

lcost_oil('lc_cap_oem',t,n) = lcost_oil('lc_capital',t,n) +
                              lcost_oil('lc_oem',t,n);

$elseif %phase%=='gdx_items'

esc
esc_j
interest_rate
interest_rate30yrs

lcost_elec
lcost_elec_co2
lcost_jel
lcost_oil

jreal_elcoal_ccs
jinv_elcoal_ccs
jinv_elcoal_noccs
jfed_elcoal_ccs
jel_elcoal_ccs
jreal_elcoal_noccs
jfed_elcoal_noccs
jel_elcoal_noccs


$endif

