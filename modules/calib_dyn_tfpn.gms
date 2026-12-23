*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/calib_dyn_tfpn.gms
* TFP dynamic calibration on Energy
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Define energy calibration method
$setglobal energy_calibration 'beta_convergence'
* options: beta_convergence, income_elasticity

* Minimum TFP value
$setglobal tfpn_min 5e-3

* Maximum TFP value
$setglobal tfpn_max 1e4
$if %baseline%=='ssp1' $setglobal tfpn_max 5e2

$setglobal calibrate_tfpn yes

* Error tolerances for convergence (in % of GDP/TPES averaged over time and regions)
$setglobal errtol_tfpn 0.1
$if %baseline%=='ssp4' $setglobal errtol_tfpn 0.2

* Calibration of TFPN only in SSP2
$if not %baseline%=='ssp2' $setglobal calibrate_tfpn no
$if %tfpscen%=='ssp2' $setglobal calibrate_tfpn yes

* Specific option for SSP5
$ifthen.ssp5 %tfpscen%=="ssp5"
$setglobal fix_tfpn_end 2125
$endif.ssp5

$ifthen.beta %energy_calibration%=='beta_convergence'
$setglobal calibrate_tfpn yes
$endif.beta

*-------------------------------------------------------------------------------

$elseif %phase%=='sets'

$if %calibrate_tfpn% =='yes' set ierr / tfpn /;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Explicit load for non-ssp2 calibration
$gdxin '%datapath%data_validation.gdx';
parameter q_en_valid_dyn(*,t,n);
$loaddc q_en_valid_dyn=q_en_valid_weo
parameter q_in_valid_dyn(*,t,n);
$loaddc q_in_valid_dyn=q_in_valid_weo
$gdxin
q_en_valid_dyn(jcalib,t,n)$(q_en_valid_dyn(jcalib,t,n) eq 0) = 1e-8;

Parameter ei(t,n), ei_global(t), ei_kali(t,n); #Energy Intensity in MJ/$[PPP]

Parameter tfpn_corr_ssp_param(ssp) 'Factor by wich growth rate of SSP2 tfpn adjusted'/
ssp1    1.015
ssp2    1
ssp3    0.9975
ssp4    1.0075
ssp5    1.012
/;

$ifthen.beta %energy_calibration%=='beta_convergence' 

* Regression coefficients
* Regression coefficients from Emmerling, Malpede, and De Cian (2022)
* constant: base convergence rate
* beta: convergence speed parameter 
* urbanisation: effect of urbanization rate
* governance: effect of governance quality
* schooling: effect of education years
Parameter encalib_coeff(*)/
constant        0.01464
beta            -0.00902
urbanisation    0.00027
governance      -0.00957
schooling       -0.00304
/;

* Adjust convergence speed according to ssp
$if %baseline%=='ssp1' encalib_coeff('beta') = -0.00902 * 1.5; # Faster convergence for SSP1
$if %baseline%=='ssp2' encalib_coeff('beta') = -0.00902;
$if %baseline%=='ssp3' encalib_coeff('beta') = -0.00902 * 0.9; # Slower convergence for SSP3
$if %baseline%=='ssp4' encalib_coeff('beta') = -0.00902 * 0.8; # Almost no convergence for SSP4 #tocheck
$if %baseline%=='ssp5' encalib_coeff('beta') = -0.00902 * 1.5; # Faster convergence for SSP5

$if %baseline%=='ssp1' encalib_coeff('constant') = 0.01464 * 0.8;  # Lower target due to sustainability
$if %baseline%=='ssp3' encalib_coeff('constant') = 0.01464 * 1.5;  # Higher target due to less efficiency
$if %baseline%=='ssp4' encalib_coeff('constant') = 0.01464 * 1.1;  # Higher target for most regions
$if %baseline%=='ssp5' encalib_coeff('constant') = 0.01464 * 0.9;  # Moderate target due to technology

$endif.beta 

$ifthen.c %calibrate_tfpn% =='yes'
errtol('tfpn')=%errtol_tfpn%;
$endif.c

Parameters 
income_el(t,n)        'Income elasticity'
income_elkali(t,n)    'Reference Income elasticity'
tfpn_err(t,n)         'Error in TFPN calibration'
tpes_delta(t,n)       'Change in TPES'
tpes_kali(t,n)        'Reference TPES'
y_delta(t,n)          'Change in GDP'
y_err(t,n)            'Error in GDP calibration'
tfpn_ssp2(t,n)        ''
tfpy_ssp2(t,n)        ''
;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

* Use TFPN calibrated in SSP2 as a reference for other scenarios
$ifthen.s2a %calibrate_tfpn%=='no'

$if not set tfpgdxssp2 $setglobal tfpgdxssp2 data_tfp_ssp2
$gdxin '%datapath%%tfpgdxssp2%.gdx'
$loaddc tfpn_ssp2=tfpn tfpy_ssp2=tfpy
$gdxin

tfpn(tfirst,n) = 1;
Loop((t,tp1)$(pre(t,tp1)),
tfpn(tp1,n) = tfpn(t,n) * (1 + ((tfpn_ssp2(tp1,n)/tfpn_ssp2(t,n))-1)) * (tfpn_corr_ssp_param('%tfpscen%')**5);
);

$endif.s2a

* Initial income elasticity: 0.4 (OECD) and in 0.55 (non-OECD). Growth rate such that in 2150, both values decline to 0.2
income_elkali(tfirst,n)$(oecd(n)) = 0.40;
income_elkali(tfirst,n)$(not oecd(n)) = 0.55;
income_elkali(tfirst, is_china(n)) = 0.20;
income_elkali(tfirst, is_india(n)) = 0.40;
income_elkali(t,n) = income_elkali(tfirst,n) * 
                     exp((year(t) - 2005) / (smax(tt,year(tt)) - 2005) *
                     log(0.20 / income_elkali(tfirst,n)));

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

if((stop_nash ne 1),
* TFPN Calibration

$ifthen.c %calibrate_tfpn%=='yes'

tpes_delta(tcalib,n)    = 1 + 1e-07;
y_delta(tcalib,n)       = 1 + 1e-07;
y_err(tcalib,n)         = 1 + 1e-07;

$ifthen.en %energy_calibration%=='income_elasticity'

* Compute income elasticity in the model
loop((t,tp1)$(pre(t,tp1)),
    tpes_delta(tp1,n) = tpes(tp1,n) / tpes(t,n) - 1;
    y_delta(tp1,n)    = Q.l('y',tp1,n) / Q.l('y',t,n) - 1;
    y_err(tp1,n)      = ykali(tp1,n) / ykali(t,n) - 1;
    income_el(tp1,n)  = div0(tpes_delta(tp1,n), y_delta(tp1,n));
);

* Update tpes kali
tpes_kali(tcalib,n) = tpes(tcalib,n);

* Elasticity rule only after calib
Loop((t,tp1)$(pre(t,tp1) and tproj(tp1)),
tpes_kali(tp1,n) = tpes_kali(t,n) * (1 + income_elkali(tp1,n) * y_err(tp1,n));
);

ei_kali(t,n) = tpes_kali(t,n) * twh2ej / (ykali(t,n) * mer2ppp(t,n));  #just as output

* BETA_CONVERGENCE APPROACH BASED ON REGRESSION
$elseif.en %energy_calibration%=='beta_convergence'

* Update tpes kali
tpes_kali(tcalib,n) = tpes(tcalib,n);
ei_kali(tcalib,n) = twh2ej * tpes_kali(tcalib,n) / (ykali(tcalib,n) * mer2ppp(tcalib,n));  # Just as output

loop((t,tp1)$(pre(t,tp1) and tproj(tp1)),

#Cross Section results from Emmerling, Malpede, and De Cian (2022)
ei_kali(tp1,n) = ei_kali(t,n) * (1 + encalib_coeff('constant') + 
                                     encalib_coeff('beta') * log(ei_kali(t,n)) + 
                                     encalib_coeff('governance') * governance(t,n) + 
                                     encalib_coeff('urbanisation') * urbanisation(t,n) + 
                                     encalib_coeff('schooling') * education_years(t,n))**tlen(t);

);

* Update tpes kali
loop((t,tp1)$(pre(t,tp1) and tproj(tp1)),

tpes_kali(tp1,n) = ei_kali(tp1,n) * ykali(tp1,n) * mer2ppp(tp1,n) / twh2ej;

);  

$endif.en

* Updating tfpn to obtain calibrated tpes
tfpn_err(t,n) = tpes(t,n) / tpes_kali(t,n) - 1;

tfpn(tcalib,n) = 1;
tfpn(t,n)$(ord(siter) ge %start_calib_iter% and tproj(t)) = tfpn(t,n) * (1 + tfpn_err(t,n));

tfpn(tlast,n) = sum(pre(t, tlast), tfpn(t,n));
tfpn(t,n)$(not tfix(t)) = max(tfpn(t,n), %tfpn_min%);
* if value is too high, set it to the maximum value after 2100 
tfpn(t,n)$(not tfix(t) and year(t) gt 2100) = min(tfpn(t,n), %tfpn_max%);

* Convergence criteria for tfpn
allerr(run,siter,'tfpn') = 100 * sum((t,n)$(not tfix(t) and tproj(t) and year(t) le 2100), abs((tpes(t,n) - tpes_kali(t,n))) / tpes_kali(t,n)) / 
                                 sum((t,n)$(not tfix(t) and tproj(t) and year(t) le 2100), 1);

$endif.c

);

*-------------------------------------------------------------------------------
$elseif %phase%=='summary_report'

* Energy Intensity
ei(t,n) = tpes(t,n) * twh2ej / (Q.l('y',t,n) * mer2ppp(t,n));
ei_global(t) = sum(n,tpes(t,n)) * twh2ej / sum(n,Q.l('y',t,n) * mer2ppp(t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'

tfpn

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Parameters
ei
ei_global
ei_kali
income_el
income_elkali
tfpn_corr_ssp_param
tfpn_err
tpes 
tpes_kali
y_err
y_delta

$endif

