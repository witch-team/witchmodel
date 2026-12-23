*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_solar.gms
* Solar calibration
* - Distribute capacity to classes matching historical data
* - Debug with "--debug_calib_solar=1"
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'


*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

alias(solar_class,solar_class2);

parameter k_en_valid_solar(jel_solar,t,n);
parameter q_en_valid_solar(jel_solar,t,n);
$gdxin '%datapath%data_validation.gdx'
$load k_en_valid_solar=k_en_valid_irena
$load q_en_valid_solar=q_en_valid_irena
$gdxin

* Last year with valid data (for both Q_EN and K_EN)
$setglobal irenalastyr 2025

* Adjust value in 2025 to current trend - impute generation using same mu as zero in irena data.
k_en_valid_solar('elpv',t,n)$(year(t) eq 2025) = 1.5 * k_en_valid_solar('elpv',t,n);
q_en_valid_solar('elpv',t,n)$(year(t) eq 2025) = valuein(2020,q_en_valid_solar('elpv',tt,n)) / 
                                                 valuein(2020,k_en_valid_solar('elpv',tt,n)) * 
                                                 k_en_valid_solar('elpv',t,n);

parameter mu_solar_calib(solar_class);
parameter delta_solar_calib(t);
parameter k_en_solar_calib(t);
parameter q_en_solar_calib(t);
parameter k_en_solar_valid(t);
parameter q_en_solar_valid(t);

$ifthen.x set debug_calib_solar 
parameter calib_table(jel_solar,t,n,*);
parameter q_en_solar_calib(t);
parameter k_en_solar_calib(t);
$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

positive variable K_EN0_SOLAR_CALIB(solar_class,t);
positive variable Q_EN0_SOLAR_CALIB(solar_class,t);
variable DIFF_QEN_SOLAR;

equation eq_calib_solar1;
equation eq_calib_solar2(t,tt,solar_class);
equation eq_calib_solar3(t);
equation eq_calib_solar4(t,solar_class,solar_class2);

eq_calib_solar1.. 
DIFF_QEN_SOLAR =e= sum(t$(year(t) le %irenalastyr%),
                        power(q_en_solar_valid(t) - 
                            sum(solar_class,mu_solar_calib(solar_class) * 
                            K_EN0_SOLAR_CALIB(solar_class,t)), 
                        2)
                    );    

eq_calib_solar2(t,tt,solar_class)$((year(t) le %irenalastyr%) and pre(tt,t)).. 
K_EN0_SOLAR_CALIB(solar_class,t) =g= K_EN0_SOLAR_CALIB(solar_class,tt) * 
                                     (1 - delta_solar_calib(t))**tlen(t);

eq_calib_solar3(t)$(year(t) le %irenalastyr%).. 
smax(tt$(year(tt) le year(t)), k_en_solar_valid(tt)) =e= 
                            sum(solar_class, K_EN0_SOLAR_CALIB(solar_class,t));

eq_calib_solar4(t,solar_class,solar_class2)$(year(t) le %irenalastyr% and ord(solar_class) eq ord(solar_class2) - 1).. 
K_EN0_SOLAR_CALIB(solar_class,t) =g= K_EN0_SOLAR_CALIB(solar_class2,t);

model opt_solar_calib / eq_calib_solar1, eq_calib_solar2, eq_calib_solar3, eq_calib_solar4 /;
opt_solar_calib.sysOut = 0;
opt_solar_calib.solPrint = 0;
opt_solar_calib.limCol = 0;
opt_solar_calib.limRow = 0;
opt_solar_calib.solvelink = 5;
option qcp=conopt;

pv_pot(n,solar_dist,solar_class) = pv_pot0(n,solar_dist,solar_class);
csp_pot(n,solar_dist,solar_class) = csp_pot0(n,solar_dist,solar_class);

* Remove small values of q_en and k_en
q_en_valid_solar(jel_solar,t,n)$(q_en_valid_solar(jel_solar,t,n) le 1e-4) = 0;
k_en_valid_solar(jel_solar,t,n)$(q_en_valid_solar(jel_solar,t,n) le 1e-4) = 0;

loop(jel_solar,
    mu_solar_calib(solar_class) = solar_mu(solar_class, jel_solar);
    loop(n,
        delta_solar_calib(t) = delta_en(jel_solar,t,n);
        q_en_solar_valid(t)$(year(t) le %irenalastyr%) = q_en_valid_solar(jel_solar,t,n);
        k_en_solar_valid(t)$(year(t) le %irenalastyr%) = k_en_valid_solar(jel_solar,t,n);
        pv_pot(n,'near',solar_class)$sameas(jel_solar, 'elpv') = max(pv_pot0(n,'near',solar_class), smax(t$(year(t) le 2100),k_en_valid_solar(jel_solar,t,n)));
        csp_pot(n,'near',solar_class)$sameas(jel_solar, 'elcsp') = max(csp_pot0(n,'near',solar_class), smax(t$(year(t) le 2100),k_en_valid_solar(jel_solar,t,n)));
        K_EN0_SOLAR_CALIB.up(solar_class,t)$(sameas(jel_solar, 'elpv') and year(t) le %irenalastyr%) = pv_pot(n,'near',solar_class);
        K_EN0_SOLAR_CALIB.up(solar_class,t)$(sameas(jel_solar, 'elcsp') and year(t) le %irenalastyr%) = csp_pot(n,'near',solar_class);
        solve opt_solar_calib using QCP minimising DIFF_QEN_SOLAR;
$ifthen.x set debug_calib_solar
        q_en_solar_calib(t)$(year(t) le %irenalastyr%) = sum(solar_class, mu_solar_calib(solar_class)*K_EN0_SOLAR_CALIB.l(solar_class,t));
        k_en_solar_calib(t)$(year(t) le %irenalastyr%) = sum(solar_class, K_EN0_SOLAR_CALIB.l(solar_class,t));        
        loop(t$(year(t) eq 2015),
        calib_table(jel_solar,t,n,'err') = (q_en_valid_solar(jel_solar,t,n) - q_en_solar_calib(t));
        calib_table(jel_solar,t,n,'err.abs') = abs(q_en_valid_solar(jel_solar,t,n) - q_en_solar_calib(t));
        calib_table(jel_solar,t,n,'err.rel')$(q_en_valid_solar(jel_solar,t,n) gt 0) = 100 * calib_table(jel_solar,t,n,'err.abs')/
            q_en_valid_solar(jel_solar,t,n);
        calib_table(jel_solar,t,n,'el.solar.valid') = q_en_valid_solar(jel_solar,t,n);
        calib_table(jel_solar,t,n,'el.solar.calib') = q_en_solar_calib(t);
        );
        put_utility 'msglog' / 'j:', jel_solar.tl, '  n:', n.tl, '  err.rel:', valuein(2015,calib_table(jel_solar,tt,n,'err.rel')), ' %   err.abs:', valuein(2015,calib_table(jel_solar,tt,n,'err.abs')), ' TWh';
        execute_unload 'debug_calib_solar.gdx';
$endif.x
        k_en0_pv(solar_class,t,n)$(sameas(jel_solar, 'elpv') and year(t) le %irenalastyr%) = K_EN0_SOLAR_CALIB.l(solar_class,t);
        k_en0_csp(solar_class,t,n)$(sameas(jel_solar, 'elcsp') and year(t) le %irenalastyr%) = K_EN0_SOLAR_CALIB.l(solar_class,t);   
        abort$(opt_solar_calib.modelstat gt %ModelStat.Locally Optimal% and opt_solar_calib.modelstat ne %ModelStat.Feasible Solution%)
            'Unable to find a solution';
    );
);


*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'
* List the items to be kept in the tfp gdx 

k_en0_pv
k_en0_csp
pv_pot
csp_pot

$endif
