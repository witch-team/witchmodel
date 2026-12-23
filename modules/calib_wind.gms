*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_wind.gms
* Wind calibration
* - Distribute capacity to classes matching historical data
* - Debug with "--debug_calib_wind=1"
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

alias(wind_class,wind_class2);

parameter k_en_valid_wind(jel_wind,t,n);
parameter q_en_valid_wind(jel_wind,t,n);
$gdxin '%datapath%data_validation.gdx'
$load k_en_valid_wind=k_en_valid_irena
$load q_en_valid_wind=q_en_valid_irena
$gdxin

* Last year with valid data (for both Q_EN and K_EN)
$setglobal irenalastyr 2025

parameter mu_wind_calib(wind_class);
parameter delta_wind_calib(t);
parameter k_en_wind_calib(t);
parameter q_en_wind_calib(t);
parameter k_en_wind_valid(t);
parameter q_en_wind_valid(t);

$ifthen.x set debug_calib_wind 
parameter calib_table(jel_wind,t,n,*);
parameter q_en_wind_calib(t);
parameter k_en_wind_calib(t);
$endif.x

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

positive variable K_EN0_WIND_CALIB(wind_class,t);
positive variable Q_EN0_WIND_CALIB(wind_class,t);
variable DIFF_QEN_WIND;

equation eq_calib_wind1;
equation eq_calib_wind2(t,tt,wind_class);
equation eq_calib_wind3(t);
equation eq_calib_wind4(t,wind_class,wind_class2);

eq_calib_wind1.. 
DIFF_QEN_WIND =e= sum(t$(year(t) le %irenalastyr%),
                        power(q_en_wind_valid(t) - 
                            sum(wind_class, mu_wind_calib(wind_class) * 
                            K_EN0_WIND_CALIB(wind_class,t)), 
                        2) #+ 0.5 *
                        #sum(wind_class$K_EN0_wind_CALIB.up(wind_class,t), 
                        #K_EN0_WIND_CALIB(wind_class,t) / 
                        #K_EN0_WIND_CALIB.up(wind_class,t))
                    );

eq_calib_wind2(t,tt,wind_class)$((year(t) le %irenalastyr%) and pre(tt,t)).. 
K_EN0_WIND_CALIB(wind_class,t) =g= K_EN0_WIND_CALIB(wind_class,tt) * 
                                     (1 - delta_wind_calib(t))**tlen(t);

eq_calib_wind3(t)$(year(t) le %irenalastyr%).. 
smax(tt$(year(tt) le year(t)), k_en_wind_valid(tt)) =e= 
                            sum(wind_class, K_EN0_WIND_CALIB(wind_class,t));

eq_calib_wind4(t,wind_class,wind_class2)$(year(t) le %irenalastyr% and ord(wind_class) eq ord(wind_class2) - 1).. 
K_EN0_WIND_CALIB(wind_class,t) =g= K_EN0_WIND_CALIB(wind_class2,t);


model opt_wind_calib / eq_calib_wind1, eq_calib_wind2, eq_calib_wind3, eq_calib_wind4 /;
opt_wind_calib.sysOut = 0;
opt_wind_calib.solPrint = 0;
opt_wind_calib.limCol = 0;
opt_wind_calib.limRow = 0;
opt_wind_calib.solvelink = 5;
option qcp=conopt;

windon_pot(n,wind_dist,wind_class) = windon_pot0(n,wind_dist,wind_class);
windoff_pot(n,wind_dist,wind_depth,wind_class) = windoff_pot0(n,wind_dist,wind_depth,wind_class);

mu_wind_calib(wind_class) = cap_factor(wind_class) * yearly_hours;
loop(jel_wind,
    loop(n,
        delta_wind_calib(t) = delta_en(jel_wind,t,n);
        q_en_wind_valid(t)$(year(t) le %irenalastyr%) = q_en_valid_wind(jel_wind,t,n);
        k_en_wind_valid(t)$(year(t) le %irenalastyr%) = k_en_valid_wind(jel_wind,t,n);
        windon_pot(n,'near',wind_class)$sameas(jel_wind, 'elwindon') = max(windon_pot0(n,'near',wind_class), smax(t$(year(t) le 2100),k_en_valid_wind(jel_wind,t,n)));
        windoff_pot(n,'near','shallow',wind_class)$sameas(jel_wind, 'elwindoff') = max(windoff_pot0(n,'near','shallow',wind_class), smax(t$(year(t) le 2100),k_en_valid_wind(jel_wind,t,n)));
        K_EN0_WIND_CALIB.up(wind_class,t)$(sameas(jel_wind, 'elwindon') and year(t) le %irenalastyr%) = windon_pot(n,'near',wind_class);
        K_EN0_WIND_CALIB.up(wind_class,t)$(sameas(jel_wind, 'elwindoff') and year(t) le %irenalastyr%) = windoff_pot(n,'near','shallow',wind_class);
        solve opt_wind_calib using QCP minimising DIFF_QEN_WIND;
        K_EN0_WIND_CALIB.l(wind_class,t)$(K_EN0_WIND_CALIB.l(wind_class,t) < 1e-10) = 0;
$ifthen.x set debug_calib_wind
        q_en_wind_calib(t)$(year(t) le %irenalastyr%) = sum(wind_class, mu_wind_calib(wind_class)*K_EN0_WIND_CALIB.l(wind_class,t));
        k_en_wind_calib(t)$(year(t) le %irenalastyr%) = sum(wind_class, K_EN0_WIND_CALIB.l(wind_class,t));        
        loop(t$(year(t) eq 2015),
        calib_table(jel_wind,t,n,'err') = (q_en_valid_wind(jel_wind,t,n) - q_en_wind_calib(t));
        calib_table(jel_wind,t,n,'err.abs') = abs(q_en_valid_wind(jel_wind,t,n) - q_en_wind_calib(t));
        calib_table(jel_wind,t,n,'err.rel')$(q_en_valid_wind(jel_wind,t,n) gt 0) = 100 * calib_table(jel_wind,t,n,'err.abs')/
            q_en_valid_wind(jel_wind,t,n);
        calib_table(jel_wind,t,n,'el.wind.valid') = q_en_valid_wind(jel_wind,t,n);
        calib_table(jel_wind,t,n,'el.wind.calib') = q_en_wind_calib(t);
        );
        put_utility 'msglog' / 'j:', jel_wind.tl, '  n:', n.tl, '  err.rel:', valuein(2015,calib_table(jel_wind,tt,n,'err.rel')), ' %   err.abs:', valuein(2015,calib_table(jel_wind,tt,n,'err.abs')), ' TWh';
        execute_unload 'debug_calib_wind.gdx';
$endif.x
        k_en0_windon(wind_class,t,n)$(sameas(jel_wind, 'elwindon') and year(t) le %irenalastyr%) = K_EN0_WIND_CALIB.l(wind_class,t);
        k_en0_windoff(wind_class,t,n)$(sameas(jel_wind, 'elwindoff') and year(t) le %irenalastyr%) = K_EN0_WIND_CALIB.l(wind_class,t);   
        abort$(opt_wind_calib.modelstat gt %ModelStat.Locally Optimal% and opt_wind_calib.modelstat ne %ModelStat.Feasible Solution%)
            'Unable to find a solution';
    );
);


*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'
* List the items to be kept in the tfp gdx 

k_en0_windon
k_en0_windoff
windon_pot
windoff_pot

$endif
