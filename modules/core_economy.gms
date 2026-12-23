*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/core_economy.gms
* Economy Module
*
* This module defines the core economic structure of the model, including:
* - Production functions and consumption patterns
* - Top-level nested CES production structure
* - Capital-labor-energy aggregation
* - Final goods and services production
* - Economic growth dynamics
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

$elseif %phase%=='sets'

set g 'Economic goods and sectors' /
    fg 'Final consumption goods and services'
/;

set iq 'Economy nodes' /
    y           'Production'
    cc          'Consumption'
    kl          'Aggregate Capital-Labor'
    fen         'Energy services'
    eifen       'Energy intensity of energy services'
    en          'Energy'
    el          'Electricity'
    el2         'Electricity (secondary level)'
    elffren     'Electricity from fossil fuels and renewables'
    elff        'Electricity from fossil fuels'
    elcoalbio  'Electricity from coal and biomass'
    nel         'Non-electric energy'
    nelog       'Non-electric energy logistics'
    ces_elhydro     'Hydroelectric power'
    ces_elnuclearback 'Nuclear power with backup'
    ces_elintren    'Intermittent renewables'
    ces_elpc        'Pulverized coal power'
    ces_elpb        'Biomass power'
    ces_eloil       'Oil-fired power'
    ces_elgas       'Gas-fired power'
    ces_nelgas      'Non-electric gas energy'
/;

set ccy(*) 'additional cost categories' / /;

set ssp 'Shared Socioeconomic Pathway baseline scenarios' / 
    ssp1 'Sustainability - Taking the Green Road'
    ssp2 'Middle of the Road' 
    ssp3 'Regional Rivalry - A Rocky Road'
    ssp4 'Inequality - A Road Divided'
    ssp5 'Fossil-fueled Development - Taking the Highway'
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* Parameters from static calibration
parameter alpha(*,t,n)  'Share parameters for CES production functions';
parameter q0(*,t,n)     'Initial calibrated quantities for each node';
parameter rho(*,t)      'Elasticity parameters for CES functions (rho = (1-sigma)/sigma)';
parameter delta0(g)     'Annual depreciation rate of final consumption goods';

* Load calibration parameters from GDX file if calibgdx is set
$ifthen.cg set calibgdx
$gdxin '%calibgdx%'
$loaddc alpha q0 delta0
$load rho
$gdxin
$endif.cg

* Load historical validation data from World Development Indicators
$gdxin %datapath%data_validation
parameter ykali_valid_wdi_ppp_2021(t,n) "Historical GDP-PPP data from WDI [Trillion USD2021/year]";
parameter ykali_valid_wdi_cst_2015(t,n) "Historical GDP-MER data from WDI [Trillion USD2015/year]";
parameter gdp_deflator(*) "Historical US-based GDP deflator data from WDI [unitless]";
parameter l_valid(t,n) "Historical population data from WDI [Million people]";
parameter i_valid(*,t,n) "Historical investment data from WDI [Trillion USD/year]";
$loaddc ykali_valid_wdi_ppp_2021 ykali_valid_wdi_cst_2015 
$loaddc l_valid=l_valid_wdi i_valid=i_valid_wdi gdp_deflator=gdp_deflator_valid_wdi
$gdxin

parameter mer2ppp(t,n) 'Conversion ratio from MER to PPP [unitless]';
mer2ppp(t,n)$(year(t) le 2020) = ykali_valid_wdi_ppp_2021(t,n) / ykali_valid_wdi_cst_2015(t,n) *
                                 gdp_deflator('2015') / gdp_deflator('2021');
mer2ppp(t,n)$(year(t) gt 2020) = valuein(2020, mer2ppp(tt,n));

* Load baseline GDP and population data from SSP scenario
parameter ykali_ppp_2010(t,n) 'SSP GDP projectionn [Trillion USD_PPP_2010/year]';
parameter ykali(t,n) 'GDP for the dynamic calibration [Trillion USD_MER_2005/year]';
parameter l(t,n) 'Population [million people]';
load_from_ssp(ykali_ppp_2010,'t,n',%baseline%,baseline)
ykali(t,n) = ykali_ppp_2010(t,n) / mer2ppp(t,n) / gdp_deflator('2010');
load_from_ssp(l,'t,n',%baseline%,baseline)

* Calculate GDP per capita in market exchange rates (MER)
parameter gdppc_kali(t,n) 'GDP per capita used for calibration [USD/person]';
gdppc_kali(t,n) = ykali(t,n) / l(t,n) * 1e6;

* Adjust historical population and GDP data up to 2020 using World Development Indicators,
* while preserving the projected growth rates from SSP scenarios after 2020

* Calculate growth rates from SSP scenario
parameter lrate(t,n) "Population growth rate from SSP";
parameter gdppcrate(t,n) "GDP per capita growth rate from SSP";

loop((t,tp1)$(pre(t,tp1)),
    lrate(tp1,n) = l(tp1,n) / l(t,n);
    gdppcrate(tp1,n) = gdppc_kali(tp1,n) / gdppc_kali(t,n);
);

* Replace values up to 2020 with historical data
l(t,n)$(year(t) le 2020) = l_valid(t,n);
gdppc_kali(t,n)$(year(t) le 2020) = ykali_valid_wdi_cst_2015(t,n) / 
                                    gdp_deflator('2015') / 
                                    l_valid(t,n) * 1e6;

* Project forward after 2020 using SSP growth rates
loop((t,tp1)$(pre(t,tp1) and (year(t) ge 2020)),
    l(tp1,n) = l(t,n) * lrate(tp1,n);
    gdppc_kali(tp1,n) = gdppc_kali(t,n) * gdppcrate(tp1,n);
);

* Calculate total GDP from per capita GDP and population
ykali(t,n) = gdppc_kali(t,n) * l(t,n) * 1e-6;

* Total Factor Productivity parameters
parameter
    tfpy(t,n) 'Total Factor Productivity for output [unitless]'
    tfpn(t,n) 'Total Factor Productivity for energy inputs [unitless]'
;

$ifthen.tg set tfpgdx
$gdxin '%tfpgdx%'
$loaddc tfpy tfpn
$gdxin
$endif.tg

* Stores the shadow price (marginal value) of the production equation constraint,
* representing the marginal cost of producing one more unit of output
parameter m_eqq_y(t,n) 'Marginal value of the production equation';

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

parameter delta(g) 'Annual capital depreciation rate by good';
delta(g) = delta0(g);

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable K(g,t,n) 'Capital stock [T$/year]';
loadvarbnd(K,'(g,t,n)',1e-5,1e-6,400);
* Fix capital in calibration years to match historical data
K.fx('fg',tcalib,n) = q0('k',tcalib,n);
* Ensure upper bound equals lower bound in calibration years
K.up(g,tcalib,n) = K.lo(g,tcalib,n);

positive variable Q(iq,t,n) 'Upper CES tree nodes [T$/year]';
loadvarbnd(Q,'(iq,t,n)',1e-5,1e-8,1e5);

* Initialize energy input node to match final energy value
Q.l('eifen',t,n) = Q.l('fen',t,n);

* Set minimum consumption level to 1% of initial GDP
* This provides a realistic lower bound for the solver
* Can be relaxed if needed for specific scenarios
Q.lo('cc',t,n) = 0.01 * ykali(tfirst,n);

positive variable I(g,t,n) 'Investment in capital goods [T$/year]';
loadvarbnd(I,'(g,t,n)',1e-5,1e-8,100);

variable COST_Y(ccy,t,n) 'Additional costs from modules subtracted from production [T$/year]';
loadvarbnd(COST_Y,'(ccy,t,n)',0,0,+1e6);

* Business-as-usual (BAU) scenario data loaded from external GDX file
* Contains baseline values for production quantities Q across all nodes, time periods and regions
variable BAU_Q(iq,t,n) 'BAU production quantities from baseline scenario [T$/year]';
execute_load '%baugdx%', BAU_Q=Q;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqk_%clt%
eqq_cc_%clt%
eqkl_%clt%
eqq_fen_%clt%
eqq_y_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

* Annual production equation
* Calculates total economic output (GDP) as:
* - CES production function of capital-labor and energy inputs
* - Adjusted for climate damages (if enabled) 
* - Net of energy system costs, emissions costs, carbon taxes and other costs
eqq_y_%clt%(t,n)$(mapn_th('%clt%'))..

    Q('y',t,n) =e= ces('y', 'kl', tfpy(t,n) * Q('kl',t,n), 'fen', Q('fen',t,n))
                   ## Climate feedback on economy (optional)
$if set dmg_feedback / OMEGA(t,n)
                   ## Subtract energy system costs
                   - sum(fuel, COST_FUEL(fuel,t,n))
                   ## Subtract emissions costs (CO2 pricing, MAC curves, sinks)
                   - sum(cce, COST_EMI(cce,t,n))
                   ## Subtract carbon tax payments
                   - sum(e_tax, ctax(e_tax,t,n) * (Q_EMI(e_tax,t,n) - Q_EMI.l(e_tax,t,n)))
                   ## Subtract additional costs on gross product
                   - sum(ccy, COST_Y(ccy,t,n))
;

* Annual consumption equation
* Calculates consumption as GDP minus all investment and operating costs:
* - Investment in final goods and adaptation
* - R&D investments (with crowding out effect)
* - Energy technology investments (power plants, grid, extraction)
* - Operating & maintenance costs for energy system
* - Additional technology costs (penalties, learning costs etc)
eqq_cc_%clt%(t,tp1,n)$(mapn_th1_last('%clt%'))..
    Q('cc',t,n) =e= Q('y',t,n)
                    ## Investment costs
                    - sum(g, I(g,t,n))                      # Final goods & adaptation
                    - sum(rd, I_RD(rd,t,n)) * rd_crowd_out # R&D with crowding out
                    - sum(jinv, I_EN(jinv,t,n))            # Energy technologies
                    - I_EN_GRID(t,n)                       # Grid infrastructure
                    - sum(extract(f), I_OUT(f,t,n))        # Resource extraction
                    ## Operating costs
                    - sum(jreal, oem(jreal,t,n) * K_EN(jreal,t,n))  # Energy O&M
                    - sum(extract(f), oem_ex(f) * Q_OUT(f,t,n))     # Extraction O&M
                    ## Other costs
                    - sum(jpenalty(j), COST_EN(j,t,n))     # Additional tech costs
;

* Capital-Labor aggregate production function
* Combines capital and labor inputs using a Cobb-Douglas function
eqkl_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('kl',t,n) =e= cobb('kl', 'k', K('fg',t,n), 'l', l(t,n));

* Capital accumulation equation
* Tracks capital stock over time accounting for depreciation and new investment
* K(t+1) = K(t)*(1-δ)^Δt + Δt*I(t)
eqk_%clt%(g,t,tp1,n)$mapn_th1('%clt%')..
    K(g,tp1,n) =e= K(g,t,n)*(1-delta(g))**tlen(t) + tlen(t) * I(g,t,n);

* Energy services production function 
* Combines energy R&D capital and energy inputs using CES function
* Includes total factor productivity for energy (tfpn)
eqq_fen_%clt%(t,n)$(mapn_th('%clt%'))..
    Q('fen',t,n) =e= ces('fen', 'krd_en', K_RD('en',t,n), 'en', tfpn(t,n) * Q('en',t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(K,'(g,t,n)')
tfix1var(I,'(g,t,n)')

* Q follows tfixvar apart from Q('cc') which follows tfix1var
loadfix(Q,'(iq,t,n)',variable)
Q.fx(iq,t,n)$((not sameas(iq,'cc')) and tfix(t)) = FIXQ.l(iq,t,n);
loop((t,tfix(tp1))$pre(t,tp1), Q.fx('cc',t,n) = FIXQ.l('cc',t,n));

tfixpar(m_eqq_y,'(t,n)')

*-------------------------------------------------------------------------------
$elseif %phase%=='summary report'

Parameter interest_rate(t,n) 'Interest rate (instantaneous short-term rates)';

* Calculate interest rate based on marginal product of capital
* First compute output elasticity wrt capital from CES production function
* Then subtract depreciation to get net return
interest_rate(t,n) = 
    # Marginal product of capital
    q0('y',t,n) * (
        * CES aggregation of capital-labor and energy services
        alpha('kl',t,n) * (tfpy(t,n) * (K.l('fg',t,n)/q0('k',t,n))**alpha('k',t,n) * 
                                      (l(t,n)/q0('l',t,n))**alpha('l',t,n))**rho('y',t) +
        alpha('fen',t,n) * (Q.l('fen',t,n)/q0('fen',t,n))**rho('y',t)
    )**(1/rho('y',t)-1) *
    
    # Derivative wrt capital input
    alpha('kl',t,n) * (tfpy(t,n) * (K.l('fg',t,n)/q0('k',t,n))**alpha('k',t,n) * 
                                  (l(t,n)/q0('l',t,n))**alpha('l',t,n))**(rho('y',t)-1) *
    tfpy(t,n) * alpha('k',t,n) * (K.l('fg',t,n)/q0('k',t,n))**(alpha('k',t,n)-1) * 
    (l(t,n)/q0('l',t,n))**alpha('l',t,n) * (1 / q0('k',t,n))

    # Apply climate damage factor if solving with damages
$if set solve_damage  / OMEGA.l(t,n)

    # Subtract depreciation rate
    - (1 - (1 - delta('fg'))**tlen(t)) / tlen(t)
;

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
g
iq

* Parameters
alpha
delta
delta0
gdp_deflator
l
mer2ppp
m_eqq_y
q0
rho
tfpn
tfpy
ykali
gdppc_kali

* Variables
I
K
Q
BAU_Q
COST_Y

$endif
