*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/core_energy.gms
* Energy sector
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

set fuel       'All energy carriers' / oil, coal, gas, uranium /
    f(fuel)    'Primary energy sources' / oil, coal, gas, uranium /
    s(fuel)    'Secondary energy sources' / /
    extract(f) 'Primary energy fuels with an extraction sector' / /
    f_mkt(f)   'Fuel markets' / oil /
    fuel_own_qfuel(fuel) / /;

set j 'Energy Sectors and Technologies' /
    en         'Energy'
    el         'Power supply sector'
    elcoalbio 'Power plant | Coal/Biomass | All'
    eligcc     'Power plant | Coal | CCS | All'
    elpc       'Power plant | Coal | w/o CCS | All'
    elpc_new   'Power plant | Coal | w/o CCS | New'
    elpc_old   'Power plant | Coal | w/o CCS | Old'
    elpc_ccs   'Power plant | Coal | CCS | Standard'
    elpc_oxy   'Power plant | Coal | CCS | Oxy-fuel'
    elcigcc    'Power plant | Coal | CCS | Integrated gasification combined cycle'
    elnuclearback 'Power plant | Nuclear | All'
    elnuclear_old 'Power plant | Nuclear | Old'
    elnuclear_new 'Power plant | Nuclear | New'
    eloil         'Power plant | Oil | All'
    eloil_new     'Power plant | Oil | New'
    eloil_old     'Power plant | Oil | Old'
    elgas         'Power plant | Gas | All'
    elgastr       'Power plant | Gas | w/o CCS | All'
    elgastr_new   'Power plant | Gas | w/o CCS | New'
    elgastr_old   'Power plant | Gas | w/o CCS | Old'
    elgasccs      'Power plant | Gas | CCS'
    nel           'Non-electric sectors'
    neloilback    'End-use | Oil | All'
    neloil        'End-use | Oil'
    nelgas        'End-use | Gas'
    nelcoal       'End-use | Coal'
    nelbio        'End-use | Biomass | All'
    nelsolidbio   'End-use | Solid biomass'
/;
alias(j,jj);

set jreal(j) 'Real Energy Technologies' /
    elpc_new, elpc_old, elpc_ccs, elpc_oxy, elcigcc, 
    elnuclear_old, elnuclear_new,
    eloil_new, eloil_old, 
    elgastr_new, elgastr_old, elgasccs,
    neloil, 
    nelgas,
    nelcoal
/;

set jel(jreal) 'Power plants' /
    elpc_new, elpc_old, elcigcc, elpc_ccs, elpc_oxy,
    eloil_new, eloil_old, 
    elgastr_new, elgastr_old, elgasccs
/;
alias(jel,jel2);

set jnel(jreal) 'Non-electric Technologies' /
    neloil, nelgas, nelcoal
/;

set jfed(jreal) 'Technologies fed by primary energy sources' /
    elpc_new, elpc_old, elcigcc, elpc_ccs, elpc_oxy,
    eloil_new, eloil_old, elgastr_new,
    elgastr_old, elgasccs,
    neloil, nelgas, nelcoal
/;

set jold(jel) 'Old technologies' /
    elpc_old, eloil_old, elgastr_old
/;

set jinv(jreal) 'Investable technologies' /
    elpc_new, elcigcc, eloil_new, elgastr_new, elgasccs, elpc_ccs, elpc_oxy
/;

set jpenalty(j) 'Technologies with cost on consumption' / /;

set jel_ren(jel) 'Renewable power plants' / /;
set jnel_ren(jreal) 'Renewable technologies for non-electrical' / /;

set jmcost_inv(jreal) 'Energy sectors with non fixed marginal cost of investments';

sets
    jreal_to_scale(jreal) 'Technology sectors subject to a 1e3 scale in K_EN during optimization' / /
    j_to_scale(j) 'Technology sectors subject to a 1e3 scale in Q_EN during optimization' / /
    jinv_to_scale(jinv) 'Technology sectors subject to a 1e3 scale in I_EN during optimization' / /
;

set map_j(j,jj) 'Tree of Energy Sectors and Technologies' /
    en.(el, nel)
    el.(elcoalbio, eloil, elgas, elnuclearback)
    elcoalbio.elpc
    elpc.(elpc_new, elpc_old)
    eligcc.(elcigcc, elpc_ccs, elpc_oxy)
    eloil.(eloil_new, eloil_old)
    elgas.(elgastr, elgasccs)
    elgastr.(elgastr_new, elgastr_old)
    nel.(neloilback, nelgas, nelcoal, nelbio)
    neloilback.neloil
/;

set jel_own_mu(jel) 'Power plants with own capacity factor' / /;
set jinv_own_k(jinv) 'Investable technologies with own capital stock' / /;

set ices_el(iq) 'CES nodes for electricity sector' / 
    ces_elnuclearback, ces_elpc, ces_elpb, ces_eloil, ces_elgas 
/;

set map_ices_el(ices_el,j) 'Mapping between CES nodes and technologies' /
    ces_elnuclearback.elnuclearback
    ces_elpc.elpc
    ces_eloil.eloil
    ces_elgas.elgas
/;

set jcalib 'Technologies for calibration' /
    elpc
    elnuclear
    elgastr
    eloil
/;

set map_calib(jcalib,jreal) 'Mapping between calibration and real technologies' /
    elpc.elpc_old
    elgastr.(elgastr_new,elgastr_old)
    elnuclear.(elnuclear_new,elnuclear_old)
    eloil.(eloil_new,eloil_old)
/;

set el_out(*) 'Electricity demand to withdraw from the production tree [TWh]' /
/;

set nel_out(*) 'Non electricity demand to withdraw from the production tree [TWh]' /
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Calibration parameters
parameters 
    mcost_inv0(j,t,n)       'Initial investment costs [T$/TW]'
    p_mkup0(fuel,t,n)       'Constant regional price markup [T$/TWh]'
    oem0(jreal,t,n)         'Operation and maintenance costs [T$/TWh]'
    mu0(jel,t,n)            'Capacity factor of maximum production [TWh/TW]'
    csi0(fuel,jfed,t,n)     'Sectoral efficiency ratio [TWh/TWh]'
    k_en0(jel,t,n)          'Initial energy capital stock [TW]'
    delta_en0(jreal,n)      'Yearly depreciation rate of power technologies'
    k_en_valid_old(*,t,n)   'Historical old capital stock validation data [TW]'
    k_en_valid_tot(*,t,n)   'Historical total capital stock validation data [TW]'
;

* Load calibration data if provided
$ifthen.cg set calibgdx
$gdxin '%calibgdx%'
$load mcost_inv0 p_mkup0 oem0 mu0 csi0 k_en0 delta_en0 k_en_valid_tot k_en_valid_old
$gdxin
$endif.cg

* Load validation data
$gdxin %datapath%data_validation
parameter k_en_valid_gem(*,t,n)     'Historical power plant capacity --- GEM [TW]';
$loaddc k_en_valid_gem
parameter q_fuel_valid_weo(*,t,n)   'Historical fuel consumption --- WEO [TWh]';
$loaddc q_fuel_valid_weo
parameter q_en_valid_weo(*,t,n)     'Historical energy production --- WEO [TWh]';
$loaddc q_en_valid_weo
parameter q_fen_valid(*,fr,t,n) 'Activity from WEO [TWh]';
$load q_fen_valid=q_fen_valid_weo
parameter fprice_valid_imf(*,t)     'Historical fuel prices --- IMF [T$/TWh]';
$loaddc fprice_valid_imf
$gdxin

* Load core energy data
$gdxin '%datapath%data_core_energy'

parameter lifetime(*,n)             'Lifetime of capital [Years]';
$loaddc lifetime

parameter csi_max_2100(fuel,jfed,n) 'Maximum sectoral efficiency achievable in 2100 [TWh/TWh]';
$loaddc csi_max_2100

* Supply curve coefficients for fuels:
* a      'Marginal cost of extraction'
* b      'Coefficient on quadratic term'
* c      'Coefficient on cumulative extraction'
* exp    'Power of cumulative extraction'
* cum0   'Cumulative extraction at time zero [millions TWh]'
* res0   'Start ultimately recoverable resources [Millions TWh]'
* resgr0 'Fixed annual growth rate of total ultimately recoverable resources'
* fast   'Fraction of total resources at which price grows fast'
* scl    'Scale up parameter from 2002 to 2005 prices'
* pfirst 'International price at 2002'
* extra  'Extra costs (e.g. conversion and enrichment for uranium)'
parameter cexs(f,*) 'Coefficients for oil, coal, gas and uranium supply curves';
$loaddc cexs

parameter el_old_start_depreciation_year(jreal,n) 'Starting period for vintaging old capital';
$loaddc el_old_start_depreciation_year

parameter p_mkup_adjust(fuel,t,n)   'Fuel/time/regions adjustment for p_mkup';
$loaddc p_mkup_adjust

$gdxin

* Technology and accounting parameters
parameter mu(jel,t,n)              'Capacity factor of maximum production [TWh/TW]';
parameter tpes(t,n)                'Total primary energy supply (direct use concept) [TWh]';
parameter tpes_wbunkers(t,n)       'Total primary energy supply with bunkers [TWh]';

* Unit conversion scalar
scalar twh2ej                      'Conversion factor TWh to EJ' / 0.0036 /;

* Production and cumulative parameters
parameter wcum(*,t)                'World cumulated quantities [TWh]';
parameter prodpp(f,t,n)            'Production by fuel [TWh]';
parameter cum_prodpp(f,t,n)        'Cumulative production by fuel [TWh]';

* Technology parameters
parameter delta_en(jreal,t,n)      'Capital depreciation rate';
parameter delta_lcost(jreal,t,n)   'Learning cost depreciation rate';
parameter csi(fuel,jfed,t,n)       'Sectoral efficiency ratio [TWh/TWh]';

*-------------------------------------------------------------------------------
$elseif %phase%=='include_dynamic_calibration_data'

mu(jel,t,n)$(not jel_own_mu(jel)) = mu0(jel,t,n);

parameter mucalib(jel,t,n);
$gdxin '%tfpgdx%'
$loaddc mucalib=mu
$gdxin
loop((jel,jcalib)$(xiny(jel,jold) and xiny(jel,jreal) and map_calib(jcalib,jel)),
  mu(jel,t,n)$(tcalib(t)) = mu0(jel,t,n);
  mu(jel,t,n)$(year(t) gt %last_year_calib%) = mucalib(jel,t,n);
);

mu('elgastr_new',t,n)$(year(t) gt %last_year_calib%) = mucalib('elgastr_new',t,n);
mu('elgastr_old',t,n)$(year(t) gt %last_year_calib%) = mucalib('elgastr_old',t,n);
mu('elnuclear_new',t,n)$(year(t) gt %last_year_calib%) = mucalib('elnuclear_new',t,n);
mu('elnuclear_old',t,n)$(year(t) gt %last_year_calib%) = mucalib('elnuclear_old',t,n);
mu('eloil_new',t,n)$(year(t) gt %last_year_calib%) = mucalib('eloil_new',t,n);
mu('eloil_old',t,n)$(year(t) gt %last_year_calib%) = mucalib('eloil_old',t,n);

parameter csicalib(fuel,jfed,t,n);
$gdxin '%tfpgdx%'
$loaddc csicalib=csi
$gdxin
csi(fuel,jfed,t,n) = csi0(fuel,jfed,t,n);
csi(fuel,jfed,t,n)$csi_max_2100(fuel,jfed,n) = min((csi0(fuel,jfed,t,n) * (2100 - year(t)) + 
                                                    csi_max_2100(fuel,jfed,n) * (year(t) - year(tfirst))) / 
                                                   (2100 - year(tfirst)), csi_max_2100(fuel,jfed,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

$ifthen.c set dynamic_calibration
mu(jel,t,n)$(not jel_own_mu(jel)) = mu0(jel,t,n);
csi(fuel,jfed,t,n) = csi0(fuel,jfed,t,n);
csi(fuel,jfed,t,n)$csi_max_2100(fuel,jfed,n) = min((csi0(fuel,jfed,t,n) * (2100 - year(t)) + 
                                                    csi_max_2100(fuel,jfed,n) * (year(t) - year(tfirst))) /
                                                   (2100 - year(tfirst)), csi_max_2100(fuel,jfed,n));
$endif.c

delta_en(jreal,t,n) = delta_en0(jreal,n);
delta_lcost(jreal,t,n) = delta_en0(jreal,n);

parameter p_mkup(fuel,t,n) 'Temporal-regional price markup [T$/TWh]';
p_mkup(fuel,t,n)$p_mkup0(fuel,t,n) = p_mkup0(fuel,t,n) * p_mkup_adjust(fuel,t,n);
    
parameter oem(jreal,t,n) 'Cost of operation and mantainance [T$/TW-year]';
oem(jreal,t,n) = oem0(jreal,t,n);
oem(jfed,t,n)$(csi('coal',jfed,t,n) or csi('biomass',jfed,t,n)) = oem(jfed,t,n) + localpll(t,n);

wcum(f,tfirst) = cexs(f,'cum0');

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

variable COST_FUEL(fuel,t,n) 'Energy sources costs [T$]';
loadvarbnd(COST_FUEL,'(fuel,t,n)',1e-5,-inf,+inf);

variable COST_EN(j,t,n) 'Energy costs [T$]';
loadvarbnd(COST_EN,'(j,t,n)',0,-inf,+inf);

* Investment and operating costs
positive variable MCOST_INV(jreal,t,n) 'Average cost of investment [T$/TW] [T$/million vehicles] [$/kWh] (batteries) [T$/GtonC] (DAC)';
loadvarbnd(MCOST_INV,'(jreal,t,n)',1e-5,1e-8,+inf);
MCOST_INV.fx(jreal,t,n)$(not jmcost_inv(jreal)) = mcost_inv0(jreal,t,n);

positive variable MCOST_FUEL(fuel,t,n) 'Average net cost of energy sources [T$/TWh]';
loadvarbnd(MCOST_FUEL,'(fuel,t,n)',1e-5,1e-12,+inf);

* Capital investments and capacity
positive variable I_EN(jinv,t,n) 'Investments in energy sectors [T$]';
loadvarbnd(I_EN,'(jinv,t,n)',1e-5,0,+inf);
I_EN.scale(jinv_to_scale,t,n) = 1e-3;

positive variable K_EN(jreal,t,n) 'Installed capacity by technology [TW]';
loadvar(K_EN,'(jreal,t,n)',1e-5);
K_EN.lo(jel,t,n) = 0;
K_EN.up(jel,t,n) = 100;
K_EN.fx(jel,tcalib,n) = k_en0(jel,tcalib,n);
K_EN.fx(jold,t,n)$(k_en0(jold,t,n) gt 1e-7 and year(t) eq 2025) = k_en0(jold,t,n);
K_EN.scale(jreal_to_scale,t,n) = 1e-3;

* Energy flows and generation
positive variable Q_IN(fuel,jfed,t,n) 'Primary energy consumption by technology [TWh]';
loadvarbndcond(Q_IN,'(fuel,jfed,t,n)','csi(fuel,jfed,t,n)',1e-5,1e-12,+inf);
Q_IN.l(fuel,jfed,t,n)$(csi(fuel,jfed,t,n) eq 0) = 0;
Q_IN.lo(fuel,jfed,t,n)$(csi(fuel,jfed,t,n) eq 0) = 0;
Q_IN.up(fuel,jfed,t,n)$(csi(fuel,jfed,t,n) eq 0) = 0;

positive variable Q_FUEL(fuel,t,n) 'Total primary energy consumption [TWh]';
loadvarbnd(Q_FUEL,'(fuel,t,n)',1e-5,0,+inf);

positive variable Q_EN(j,t,n) 'Energy generation by sector/technology [TWh]';
loadvarbnd(Q_EN,'(j,t,n)',1e-5,1e-12,+inf);
Q_EN.l(j,t,n)$(Q_EN.l(j,t,n) eq 0) = 1e-8;
Q_EN.lo('en',t,n) = 2e-4;
Q_EN.lo('el',t,n) = 1e-4;
Q_EN.lo('nel',t,n) = 1e-4;
Q_EN.scale(j_to_scale,t,n) = 1e-3;

* Handle depreciation of old capacity
loop((t,tm1)$(pre(tm1,t) and tproj(t)),
    K_EN.fx(jold,t,n)$(K_EN.lo(jold,t,n) lt K_EN.up(jold,t,n)) = K_EN.l(jold,tm1,n) * (1 - delta_en(jold,t,n))**tlen(tm1);
);

* Eloil phaseout
loop((t,tp1)$(pre(t,tp1) and (year(t) ge 2020) and (not tfix(tp1))),
    I_EN.up('eloil_new',t,n) = 0;
);

* Allow disinvestment to match historical data
loop((t,tp1)$pre(t,tp1), 
    I_EN.lo(jinv,t,n)$(tcalib(t) and K_EN.lo(jinv,tp1,n) eq K_EN.up(jinv,tp1,n)) = -1e-2;
)

* Final energy consumption
positive variable QEL_OUT(el_out,ices_el,t,n) 'Final electricity consumption outside production function [TWh]';
loadvarbnd(QEL_OUT,'(el_out,ices_el,t,n)',1e-5,0,1e5);

positive variable QNEL_OUT(nel_out,j,t,n) 'Final non-electric energy consumption outside production function [TWh]';
loadvarbnd(QNEL_OUT,'(nel_out,j,t,n)',1e-10,0,1e5);

* Scale factors for optimization
Q.scale('ces_elintren',t,n) = 1e-3;
Q.lo('ces_elpb',t,n) = 1e-12;

* Fuel prices
positive variable FPRICE(fuel,t) 'Global fuel prices [T$/TWh]';
loadvarbnd(FPRICE,'(fuel,t)',0,0,+Inf);
FPRICE.fx('oil',tcalib) = fprice_valid_imf('oil',tcalib);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eq_mkt_clearing_oil_%clt%
eqcost_pes_%clt%
eqcost_ses_%clt%
eqk_en_%clt%
eqq_ces_el_%clt%
eqq_ces_nelgas_%clt%
eqq_el2_%clt%
eqq_el_%clt%
eqq_elff_%clt%
eqq_elcoalbio_%clt%
eqq_en_%clt%
eqq_en_in_%clt%
eqq_en_mu_%clt%
$if set no_retirement_before_year eqq_en_mu_nor_%clt%
$if set no_retirement_before_year eqq_en_mu_nor1_%clt%
$if set no_retirement_before_year eqq_en_mu_nor2_%clt%
$if set no_retirement_before_year eqq_en_mu_nor3_%clt%
eqq_en_tree_%clt%
eqq_nel_%clt%
eqq_nelog_%clt%
eqq_fuel_%clt%
eqq_elffren_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

*-------------------------------------------------------------------------------
* Production - Energy sector
*-------------------------------------------------------------------------------

eqq_en_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('en',t,n) =e= ces('en', 'el', Q('el',t,n), 'nel', Q('nel',t,n));

*-------------------------------------------------------------------------------
* Production - Electrical sector
*-------------------------------------------------------------------------------

eqq_el_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('el',t,n) =e= lin('el', 'el2', Q('el2',t,n), 'elhydro', Q('ces_elhydro',t,n));

eqq_el2_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('el2',t,n) =e= ces('el2', 'elffren', Q('elffren',t,n), 'elnuclearback', Q('ces_elnuclearback',t,n));

eqq_elffren_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('elffren',t,n) =e= ces('elffren', 'elff', Q('elff',t,n), 'elintren', Q('ces_elintren',t,n));
    
eqq_elff_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('elff',t,n) =e= ces3('elff', 'elcoalbio', Q('elcoalbio',t,n), 'eloil', Q('ces_eloil',t,n), 'elgas', Q('ces_elgas',t,n));

eqq_elcoalbio_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('elcoalbio',t,n) =e= ces('elcoalbio', 'elpb', (Q('ces_elpb',t,n) + Q_EN('elbigcc',t,n)), 'elpc', (Q('ces_elpc',t,n) + Q_EN('elcigcc',t,n) + Q_EN('elpc_ccs',t,n) + Q_EN('elpc_oxy',t,n)));

eqq_ces_el_%clt%(ices_el,t,n)$(mapn_th('%clt%') and (sum(j$map_ices_el(ices_el,j),1) gt 0))..
    Q(ices_el,t,n) =e= sum(j$map_ices_el(ices_el,j), Q_EN(j,t,n)) - sum(el_out, QEL_OUT(el_out,ices_el,t,n));

*-------------------------------------------------------------------------------
* Production - Non-electrical sector
*-------------------------------------------------------------------------------

eqq_nel_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('nel',t,n) =e= lin3('nel', 'nelcoal', Q_EN('nelcoal',t,n), 'nelog', Q('nelog',t,n), 'neltrbiomass', Q_EN('neltrbiomass',t,n));

eqq_nelog_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('nelog',t,n) =e= ces3('nelog', 'neloil', Q_EN('neloilback',t,n), 'nelgas', Q('ces_nelgas',t,n), 'nelsolidbio', Q_EN('nelsolidbio',t,n));

eqq_ces_nelgas_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('ces_nelgas',t,n) =e= Q_EN('nelgas',t,n) - sum(nel_out, QNEL_OUT(nel_out,'nelgas',t,n));

*-------------------------------------------------------------------------------
* Primary and Secondary Energy Supply
*-------------------------------------------------------------------------------

eqq_fuel_%clt%(fuel,t,n)$(mapn_th('%clt%') and not fuel_own_qfuel(fuel))..
    Q_FUEL(fuel,t,n) =e= sum(jfed$(csi(fuel,jfed,t,n)), Q_IN(fuel,jfed,t,n));

*-------------------------------------------------------------------------------
* Energy Costs
*-------------------------------------------------------------------------------

* Primary energy supply costs (net of extraction revenues)
eqcost_pes_%clt%(f,t,n)$(mapn_th('%clt%') and (not sameas(f,'biomass')))..
    COST_FUEL(f,t,n) =e= MCOST_FUEL(f,t,n) * Q_FUEL(f,t,n) - 
                         (FPRICE.l(f,t) * Q_OUT(f,t,n))$(extract(f));

* Secondary energy supply costs 
eqcost_ses_%clt%(s,t,n)$(mapn_th('%clt%'))..
    COST_FUEL(s,t,n) =e= MCOST_FUEL(s,t,n) * Q_FUEL(s,t,n);

*-------------------------------------------------------------------------------
* Market Clearing
*-------------------------------------------------------------------------------

eq_mkt_clearing_oil_%clt%(t,'%clt%')$(internal('oil') and tproj(t))..
    sum(n$(mapn('%clt%') and trading_t('oil',t,n)),
        Q_FUEL('oil',t,n) + sum(jbunk, BUNK_FUEL(jbunk,'oil',t,n)) - Q_OUT('oil',t,n)
    ) =e= 0;

*-------------------------------------------------------------------------------
* Capital Stock Evolution
*-------------------------------------------------------------------------------

eqk_en_%clt%(jinv,t,tp1,n)$(mapn_th1('%clt%') and (not jinv_own_k(jinv)) and pre(t,tp1))..
    K_EN(jinv,tp1,n) =e= K_EN(jinv,t,n) * (1 - delta_en(jinv,tp1,n))**tlen(t) + 
                         tlen(t) * I_EN(jinv,t,n) / MCOST_INV(jinv,t,n);

*-------------------------------------------------------------------------------
* Capacity Constraints
*-------------------------------------------------------------------------------

* Standard capacity utilization constraint
eqq_en_mu_%clt%(jel,t,n)$(mapn_th('%clt%') and (not jel_own_mu(jel)))..
    Q_EN(jel,t,n) =l= mu(jel,t,n) * K_EN(jel,t,n);

$ifthen.c set no_retirement_before_year
* Minimum capacity utilization constraints before retirement year

* 95% minimum utilization until retirement year
eqq_en_mu_nor_%clt%(jel,jfed,t,n)$(mapn_th('%clt%') and sameas(jfed,jel) and 
                                   (csi('coal',jfed,t,n) > 0 or csi('gas',jfed,t,n) > 0 or 
                                    csi('oil',jfed,t,n) > 0 or csi('solidbio',jfed,t,n) > 0) and
                                   (not jel_own_mu(jel)) and 
                                   year(t) le %no_retirement_before_year%)..
    Q_EN(jel,t,n) =g= 0.95 * mu(jel,t,n) * K_EN(jel,t,n);

* 75% minimum utilization for 5 years after retirement year
eqq_en_mu_nor1_%clt%(jel,jfed,t,n)$(mapn_th('%clt%') and sameas(jfed,jel) and 
                                    (csi('coal',jfed,t,n) > 0 or csi('gas',jfed,t,n) > 0 or 
                                     csi('oil',jfed,t,n) > 0 or csi('solidbio',jfed,t,n) > 0) and
                                    (not jel_own_mu(jel)) and 
                                    year(t) le %no_retirement_before_year% + 5)..
    Q_EN(jel,t,n) =g= 0.75 * mu(jel,t,n) * K_EN(jel,t,n);

* 50% minimum utilization for 10 years after retirement year  
eqq_en_mu_nor2_%clt%(jel,jfed,t,n)$(mapn_th('%clt%') and sameas(jfed,jel) and 
                                    (csi('coal',jfed,t,n) > 0 or csi('gas',jfed,t,n) > 0 or 
                                     csi('oil',jfed,t,n) > 0 or csi('solidbio',jfed,t,n) > 0) and
                                    year(t) le %no_retirement_before_year% + 10)..
    Q_EN(jel,t,n) =g= 0.5 * mu(jel,t,n) * K_EN(jel,t,n);

* 50% minimum utilization for 10 years after retirement year  
eqq_en_mu_nor3_%clt%(jel,jfed,t,n)$(mapn_th('%clt%') and sameas(jfed,jel) and 
                                    (csi('coal',jfed,t,n) > 0 or csi('gas',jfed,t,n) > 0 or 
                                     csi('oil',jfed,t,n) > 0 or csi('solidbio',jfed,t,n) > 0) and
                                    year(t) le %no_retirement_before_year% + 15)..
    Q_EN(jel,t,n) =g= 0.1 * mu(jel,t,n) * K_EN(jel,t,n);

$endif.c 

*-------------------------------------------------------------------------------
* Technology Efficiency and Aggregation
*-------------------------------------------------------------------------------

* Energy conversion efficiency
eqq_en_in_%clt%(jfed,t,n)$(mapn_th('%clt%') and (sum(fuel$csi(fuel,jfed,t,n),1)))..
    Q_EN(jfed,t,n) =e= sum(fuel$csi(fuel,jfed,t,n), 
                          csi(fuel,jfed,t,n) * Q_IN(fuel,jfed,t,n));

* Technology aggregation relationships
eqq_en_tree_%clt%(j,t,n)$(mapn_th('%clt%') and (sum(jj$map_j(j,jj),1)))..
    Q_EN(j,t,n) =e= sum(jj$map_j(j,jj), Q_EN(jj,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfix1var(I_EN,'(jinv,t,n)')
tfixvar(COST_EN,'(j,t,n)')
tfixvar(COST_FUEL,'(fuel,t,n)')
tfixvar(K_EN,'(jreal,t,n)')
tfixvar(MCOST_INV,'(jreal,t,n)')
tfixvar(MCOST_FUEL,'(fuel,t,n)')
tfixvar(Q_EN,'(j,t,n)')
tfixvar(QEL_OUT,'(el_out,ices_el,t,n)')
tfixvar(QNEL_OUT,'(nel_out,j,t,n)')
tfixvar(Q_IN,'(fuel,jfed,t,n)')
tfixvar(Q_FUEL,'(fuel,t,n)')
tfixvar(FPRICE,'(fuel,t)')

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

* World cumulative fuel demand
loop((tnofirst(t),tm1)$pre(tm1,t),
    wcum(f,t) = wcum(f,tm1) + tlen(t) * sum(n, Q_FUEL.l(f,tm1,n) * 1e-6);
);

* Nuclear and Renewables are accounted as direct-use equivalent
tpes(t,n) = sum(f$(not sameas(f,'uranium')), Q_FUEL.l(f,t,n)) +
            Q_FUEL.l('uranium',t,n) * csi('uranium','elnuclear_new',t,n) + 
            Q_EN.l('elhydro',t,n) + Q_EN.l('elwind',t,n) + Q_EN.l('elsolar',t,n);

* Nuclear and Renewables are accounted as direct-use equivalent
tpes_wbunkers(t,n) = sum(f$(not sameas(f,'uranium')), Q_FUEL.l(f,t,n)) +
                     Q_FUEL.l('uranium',t,n) * csi('uranium','elnuclear_new',t,n) + 
                     Q_EN.l('elhydro',t,n) + 
                     Q_EN.l('elwind',t,n) + 
                     Q_EN.l('elsolar',t,n) + 
                     sum(jbunk,BUNK_FUEL.l(jbunk,'oil',t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='tfpgdx_items'

mu
csi

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
extract
fuel
f
s
f_mkt
ices_el
j
j_to_scale
jcalib
jel
jel_own_mu
jel_ren
jfed
jinv
jinv_own_k
jinv_to_scale
jmcost_inv
jnel
jnel_ren
jold
jpenalty
jreal
jreal_to_scale
map_ices_el
map_j
el_out
nel_out

* Parameters
cexs
csi
csi0
cum_prodpp
delta_en
delta_en0
delta_lcost
lifetime
k_en0
localpll
mcost_inv0
mu
mu0
oem
oem0
p_mkup
p_mkup0
prodpp
twh2ej
wcum
tpes

* Variables
COST_EN
COST_FUEL
FPRICE
I_EN
K_EN
MCOST_FUEL
MCOST_INV
QEL_OUT
QNEL_OUT
Q_EN
Q_FUEL
Q_IN

$endif
