*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_bunkers_maritime.gms
* Maritime module
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

* Maritime CO2 Emissions
set e / 
co2_bunk_sea
/;

set map_e(e,ee) 'Relationships between Sectoral Emissions' /
co2_bunk.co2_bunk_sea
/;

set e_tax(e) 'Taxed emissions' /
co2_bunk_sea
/;

set sys 'emission adjustement inventory' /
co2_bunk_sea 
/;

set j            / bunk_sea /;
set jreal(j)     / bunk_sea /;
set jfed(jreal)  / bunk_sea /;
set jbunk(jfed)  / bunk_sea /;
set jpenalty(j)  / bunk_sea /;


set fuel_bunk(fuel,jbunk) 'map fuel and bunker sector' / 
advbiofuel.bunk_sea
oil.bunk_sea
trbiofuel.bunk_sea
rhc.bunk_sea
/;

* Unit of ships = Mdwt (million dead weight ton)
set jship 'All Ship'                   / tankerD, bulkD, containerD, 
                                         tankerF, bulkF, containerF /;
set jshipD(jship) 'Diesel ship'        / tankerD, bulkD, containerD/;
set jshipF(jship) 'Fuel-cell ship'     / tankerF, bulkF, containerF/;
set jship_tanker(jship) 'Tanker ship'  / tankerD, tankerF/;
set jship_bulk(jship) 'Bulk ship'      / bulkD, bulkF/;
set jship_container(jship) 'Container' / containerD, containerF/;

set cc 'Shipping cargo category'    / croil, petprod, dcargo /;

set ccy /
ship
/;

*------------------------------------------------------------------------------
$elseif %phase%=='include_data'

parameter trade_c0(cc,n) 'Amount of trade per cargo type in 2020 [Mt-nm]';
trade_c0('croil',n) = 60 * 0.1611 * (ykali('4',n)/sum(nn,ykali('4',nn))) * 1e6;
trade_c0('petprod',n) = 60 * 0.1128 * (ykali('4',n)/sum(nn,ykali('4',nn))) * 1e6 ;
trade_c0('dcargo',n) = 60 * 0.7261 * (ykali('4',n)/sum(nn,ykali('4',nn))) * 1e6 ;

parameter sea_ela(cc,*,t,n) 'Elasticities on seaborne trade';
* Oil price elasticity on cargo trade demand
* Source: https://www.sciencedirect.com/science/article/pii/S2590198220300191
sea_ela('croil','oil',t,n) = 0.8;
sea_ela('petprod','oil',t,n) = -0.19;
sea_ela('dcargo','oil',t,n) = 0.13;

* Source: https://www.imo.org/en/ourwork/Environment/Pages/Fourth-IMO-Greenhouse-Gas-Study-2020.aspx
parameter ship_productivity(jship,t,n) 'Ship productivity value [ton-mile/dwt.year]'; 
ship_productivity(jship,t,n) = 30000;

parameter fuel_cons_ship0(jship)  'Initial Fuel consumption of ships [TWh/Mt-nm]';
parameter fuel_cons_ship(jship,t,n) 'Fuel consumption of ships [TWh/Mt-nm]';

* Source: https://wwwcdn.imo.org/localresources/en/OurWork/Environment/Documents/Fourth%20IMO%20GHG%20Study%202020%20Executive-Summary.pdf
fuel_cons_ship0(jship_tanker) = 6.34 * 1e-5;
fuel_cons_ship0(jship_bulk) = 3.82 * 1e-5;
fuel_cons_ship0(jship_container) = 6.22 * 1e-5;

parameter trade_c(cc,t,n) 'Regional Specific Trade Volume [Mt-nm]';

parameter ship_lr(t) 'Shipping fuel efficiency improvement rate';
ship_lr(t) = 0.2;
parameter alt_cap 'Fuel alternating %cap over one time step';
alt_cap = 0.5;

*------------------------------------------------------------------------
$elseif %phase%=='compute_data'

lifetime(jship,n) = 22; #
parameter ship_delta_en(jship); #constant as in transport
ship_delta_en(jship) = smax(n, depreciation_rate(jship));

parameter fc_ship_size; #GW/dwt
fc_ship_size = 1e-5;

#Shipping fuel consumption efficiency improvement overtime
fuel_cons_ship(jship,t,n)$(year(t) le 2020) = fuel_cons_ship0(jship);
fuel_cons_ship(jship,t,n)$(year(t) gt 2020) = fuel_cons_ship0(jship) * (tperiod(t)+1)**(-1*ship_lr(t));

*------------------------------------------------------------------------------
$elseif %phase%=='vars'

positive variable I_SHIP(jship,t,n) 'Yearly investment on ship vessels [T$]';
loadvarbnd(I_SHIP,'(jship,t,n)',1e-10,1e-10,50);

positive variable TRADE_T(t,n) 'Aggregated Regional Trade Volume [Mt-nm]';

positive variable SHIP_MCOST(jship,t,n) 'Investment cost of Ships [T$/mdwt]';
loadvarbnd(SHIP_MCOST,'(jship,t,n)',0.001,1e-10,+inf);
SHIP_MCOST.fx('tankerD',t,n) = 0.00033;
SHIP_MCOST.fx('containerD',t,n) = 0.000343;
SHIP_MCOST.fx('bulkD',t,n) = 0.000924;
SHIP_MCOST.fx('tankerF',t,n)= SHIP_MCOST.l('tankerD',t,n) + MCOST_INV.l('fuelcell',t,n) * fc_ship_size;
SHIP_MCOST.fx('containerF',t,n)= SHIP_MCOST.l('containerD',t,n) + MCOST_INV.l('fuelcell',t,n) * fc_ship_size;
SHIP_MCOST.fx('bulkF',t,n)= SHIP_MCOST.l('bulkD',t,n) + MCOST_INV.l('fuelcell',t,n) * fc_ship_size;

positive variable K_SHIP(jship,t,n) 'Available deadweight ton of ships [Mdwt]';
loadvarbnd(K_SHIP,'(jship,t,n)',1e-6,0,inf);
#Source: https://eto.dnv.com/2021/maritime-forecast-2050/
K_SHIP.lo(jship,t,n) = 0;
K_SHIP.fx('tankerD',t,n)$((year(t) le 2020)) = 0.6 * 2060 * 0.287 * (ykali(t,n)/sum(nn,ykali(t,nn)));
K_SHIP.fx('containerD',t,n)$((year(t) le 2020)) = 0.6 * 2060 * 0.134 * (ykali(t,n)/sum(nn,ykali(t,nn)));
K_SHIP.fx('bulkD',t,n)$((year(t) le 2020)) = 0.6 * 2060 * 0.426 * (ykali(t,n)/sum(nn,ykali(t,nn)));
K_SHIP.up(jshipF,t,n)$((year(t) le 2020)) = 0;

BUNK_FUEL.fx('bunk_sea',fuel,t,n)$(year(t) le 2020) = bunk_fuel_valid('bunk_sea',fuel,t) * ykali(t,n) / sum(nn,ykali(t,nn));

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqbunk_sea1_%clt%
eqbunk_sea2_%clt%
eq_ships1_%clt%
eq_ships2_%clt%
eq_depr_k_ship_%clt%
eqq_cost_ship_%clt%
eq_bunkfuel_fluc1_%clt%
eq_bunkfuel_fluc2_%clt%
eq_qemi_bunk_sea_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

*- Fuel connected to ships (calibrated until 2020)
eqbunk_sea1_%clt%(t,n)$(mapn_th('%clt%') and year(t) gt 2020)..
    sum(fuel$fuel_bunk(fuel,'bunk_sea'), BUNK_FUEL('bunk_sea',fuel,t,n)) =e= 
        sum(jshipD, fuel_cons_ship(jshipD,t,n) * ship_productivity(jshipD,t,n) * K_SHIP(jshipD,t,n));
 
*- Hydrogen Fuel connected to ships (calibrated until 2020)
eqbunk_sea2_%clt%(t,n)$(mapn_th('%clt%'))..
    BUNK_FUEL_H2('bunk_sea',t,n) =e= 
        sum(jshipF, fuel_cons_ship(jshipF,t,n) * ship_productivity(jshipF,t,n) * K_SHIP(jshipF,t,n));

*- Number of ships related to the amount of trade
eq_ships1_%clt%(t,n)$(mapn_th('%clt%') and (year(t) gt 2020))..
    K_SHIP('tankerD',t,n) * ship_productivity('tankerD',t,n) +
    K_SHIP('tankerF',t,n) * ship_productivity('tankerF',t,n) =g=
    trade_c('croil',t,n) + trade_c('petprod',t,n);

*- Number of ships related to the amount of trade
eq_ships2_%clt%(t,n)$(mapn_th('%clt%') and (year(t) gt 2020)).. 
    K_SHIP('containerD',t,n) * ship_productivity('containerD',t,n) +
    K_SHIP('bulkD',t,n) * ship_productivity('bulkD',t,n) +
    K_SHIP('containerF',t,n) * ship_productivity('containerF',t,n) +
    K_SHIP('bulkF',t,n) * ship_productivity('bulkF',t,n) =g=
    trade_c('dcargo',t,n);

* Compute the depreciation of ship vessels
eq_depr_k_ship_%clt%(jship,t,tp1,n)$(mapn_th1('%clt%') and year(t) gt 2020)..
    K_SHIP(jship,tp1,n) =e= K_SHIP(jship,t,n) * (1 - ship_delta_en(jship))**tlen(t) +
                        tlen(t) * I_SHIP(jship,t,n) / (SHIP_MCOST(jship,t,n));

* total costs of ship vessel production
eqq_cost_ship_%clt%(t,n)$(mapn_th('%clt%') and year(t) gt 2020)..
    COST_Y('ship',t,n) =e= sum(jship, (I_SHIP(jship,t,n) + (K_SHIP(jship,t,n) * SHIP_MCOST(jship,t,n) * 0.04)));

* Constraint to avoid sudden jumps in fuel change.
eq_bunkfuel_fluc1_%clt%(fuel,t,tp1,n)$((mapn_th1('%clt%')) and year(t) gt 2020 and (not sameas(fuel,'oil'))) ..
    BUNK_FUEL('bunk_sea',fuel,tp1,n) =g= BUNK_FUEL('bunk_sea',fuel,t,n) * (1-alt_cap);

eq_bunkfuel_fluc2_%clt%(fuel,t,tp1,n)$((mapn_th1('%clt%')) and year(t) gt 2020 and (not sameas(fuel,'oil'))) ..
    BUNK_FUEL('bunk_sea',fuel,tp1,n) =l= BUNK_FUEL('bunk_sea',fuel,t,n) * (1+alt_cap);

eq_qemi_bunk_sea_%clt%(t,n)$(mapn_th('%clt%'))..
    Q_EMI('co2_bunk_sea',t,n) =e= 
    sum(fuel$fuel_bunk(fuel,'bunk_sea'), emi_st(fuel) * emi_sys('co2_bunk_sea',t,n) * BUNK_FUEL('bunk_sea',fuel,t,n));

*--------------------------------------------------------------------
$elseif %phase%=='before_solve'

#GDP elasticity on cargo trade demand
#Source: https://www.sciencedirect.com/science/article/pii/S2590198220300191
sea_ela('croil','gdp',t,n)$(gdppc(t,n) > 12500) = 0.4;
sea_ela('croil','gdp',t,n)$((gdppc(t,n) < 12500) and (gdppc(t,n) > 1200)) = -0.02;
sea_ela('croil','gdp',t,n)$(gdppc(t,n) < 1200) = -0.12;
sea_ela('petprod','gdp',t,n)$(gdppc(t,n) > 12500) = -0.03;
sea_ela('petprod','gdp',t,n)$((gdppc(t,n) < 12500) and (gdppc(t,n) > 1200)) = 0.41;
sea_ela('petprod','gdp',t,n)$(gdppc(t,n) < 1200) = -0.09;
sea_ela('dcargo','gdp',t,n)$(gdppc(t,n) > 12500) = 0.44;
sea_ela('dcargo','gdp',t,n)$((gdppc(t,n) < 12500) and (gdppc(t,n) > 1200)) = -0.08;
sea_ela('dcargo','gdp',t,n)$(gdppc(t,n) < 1200) = -0.17;

* Trade calculation based on its elasticities on fuel price & GDP
trade_c(cc,t,n)$(year(t) le 2020) = trade_c0(cc,n);
trade_c(cc,t,n)$(year(t) gt 2020 and year(t) lt 2145) = valuein(2020,trade_c(cc,tt,n)) * 
                    exp(sea_ela(cc,'gdp',t,n) * log(Q.l('y',t,n) / valuein(2020,Q.l('y',tt,n))) +
                        sea_ela(cc,'oil',t,n) * log((MCOST_FUEL.l('oil',t,n)) / 
                                              valuein(2020,MCOST_FUEL.l('oil',tt,n))));                                              
trade_c(cc,t,n)$(year(t) gt 2140) = valuein(2140, trade_c(cc,tt,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='dynamic_calibration'

emi_sys('co2_bunk_sea',t,n)$(year(t) le 2020) = wemi_valid_bunk('co2_bunk_sea',t) / 
        sum(nn,sum(fuel$fuel_bunk(fuel,'bunk_sea'), emi_st(fuel) * BUNK_FUEL.l('bunk_sea',fuel,t,nn)));
emi_sys('co2_bunk_sea',t,n)$(year(t) gt 2020) = valuein(2020, emi_sys('co2_bunk_sea',tt,n));

*------------------------------------------------------------------------------
$elseif %phase%=='fix_variables'

tfixvar(K_SHIP,'(jship,t,n)')
tfix1var(I_SHIP,'(jship,t,n)')

*------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

K_SHIP
I_SHIP
TRADE_T
SHIP_MCOST

trade_c
sea_ela
fuel_cons_ship

$endif
