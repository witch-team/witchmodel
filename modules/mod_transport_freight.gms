*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_transport_freight.gms
* Road Freight Transport
*-------------------------------------------------------------------------------

$ifthen %phase%=='sets'

* define modeled sector
set j                       / trad_stfr_old, trad_stfr_new, edv_stfr_old, edv_stfr_new, fcv_stfr, frt, frt_oil, frt_biomass/;
set jreal(j)                / trad_stfr_old, trad_stfr_new, edv_stfr_old, edv_stfr_new, fcv_stfr /;
set jfed(jreal)             / trad_stfr_old, trad_stfr_new /;
set jinv(jreal)             / trad_stfr_old, trad_stfr_new, edv_stfr_old, edv_stfr_new, fcv_stfr /;
set jfixed_mcost_inv(jreal) / trad_stfr_old, trad_stfr_new /;

set jfrt(jreal) 'Road Freight Vehicle technologies'
                            / trad_stfr_old, trad_stfr_new, edv_stfr_old, edv_stfr_new, fcv_stfr /;
alias(jfrt,jjfrt)
set jfedfrt(jfed) 'Road Freight Vehicle technologies with fuel feeding'
                            / trad_stfr_old, trad_stfr_new /;
set jfrt_invfix(jfrt)       / trad_stfr_old, trad_stfr_new /;
set jfrt_inv(jinv)          / trad_stfr_old, trad_stfr_new, edv_stfr_old, edv_stfr_new, fcv_stfr /;
set jfed_tr(jfed)           / trad_stfr_old, trad_stfr_new /;
set jfrt_old(jfrt)          / edv_stfr_old, trad_stfr_old /;
set jfrt_new(jfrt)          / edv_stfr_new, trad_stfr_new, fcv_stfr /;

set jfrt_same_motor(jfrt,jjfrt) / 
    trad_stfr_new.(trad_stfr_old,trad_stfr_new)
    edv_stfr_new.(edv_stfr_old,edv_stfr_new)
    fcv_stfr.(fcv_stfr)
/;


set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
    en.frt
    frt.(trad_stfr_old, trad_stfr_new)
/;

set jmcost_inv(jreal)       / trad_stfr_old, trad_stfr_new, edv_stfr_old, edv_stfr_new, fcv_stfr /;

set frt_qact(fuel,jfed) 'mapping of activities for transport sectors' /
    oil.(trad_stfr_old, trad_stfr_new)
    trbiofuel.(trad_stfr_old, trad_stfr_new)
    advbiofuel.(trad_stfr_old, trad_stfr_new)
    rhc.(trad_stfr_old, trad_stfr_new)
    # h2.fcv_stfr
/;

set el_out /
    edv_stfr_old, edv_stfr_new
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_transport_freight'
*scalar alfa /0.3/ 'for accounting storage tank in trucks' ;
parameter stfr_total(t,n) 'Total number of freight vehicles [million]';
parameter km_demand_stfr(t,n) 'Freight vehicle kilometre demand [million km]';
parameter service_demand_stfr(t,n) 'Total demand for freight travel [million tkm]';
parameter km_demand_pv_stfr(t,n) 'Freight kilometre demand per vehicle [km/vehicle]';
parameter km_demand_pv_deviation_stfr(t,n) 'Relative freight kilometre demand wrt 2005';
parameter load_factor_stfr(t,n)  'Freight vehicle load factor - N. of tons per vehicle [tons/vehicle]';
parameter fuel_efficiency_stfr(jfrt,t,n) 'Fuel efficiency of vehicles, should be 1 in base year [adimensional]';
parameter fuel_cons_stfr(jfrt,t,n) 'Yearly fuel consumption per freight vehicle [TWh/million vehicles], i.e. [MWh/vehicle]';
parameter k_veh_stfr(jfrt,t,n) 'Number of freight vehicles per type of fuel for each year [thousands]';

* https://theicct.org/wp-content/uploads/2022/01/Final-Report-eTruck-Virtual-Teardown-Public-Version.pdf average Hydrogen Storage System
parameter htank_cost_stfr /94700/ ;
* parameter htank_cost_stfr /15548/ ;

parameter k_veh_trad_stfr(t,n)  'Number of traditional freight in thousands of vehicles [thousands]' ;
$loaddc k_veh_trad_stfr
k_veh_trad_stfr(t,n)$(k_veh_trad_stfr(t,n) eq 0 and year(t) eq 2005) = 2 * valuein(2010,k_veh_trad_stfr(tt,n)) - valuein(2025, k_veh_trad_stfr(tt,n));
* Fix inconsistencies
k_veh_trad_stfr(t,'sasia')$(year(t) eq 2020) = 2 * valuein(2015, k_veh_trad_stfr(tt,'sasia')) 
                                                 - valuein(2010, k_veh_trad_stfr(tt,'sasia'));
k_veh_trad_stfr(t,'indonesia')$(year(t) eq 2020) = 2 * valuein(2015, k_veh_trad_stfr(tt,'indonesia')) 
                                                 - valuein(2010, k_veh_trad_stfr(tt,'indonesia'));
k_veh_stfr('trad_stfr_old',t,n) = k_veh_trad_stfr(t,n);

* k_veh_stfr('trad_stfr','1',n)$(k_veh_stfr('trad_stfr','1',n) eq 0) = 2*k_veh_stfr('trad_stfr','2',n) - k_veh_stfr('trad_stfr','3',n);

$ontext
ISSUES WITH ANFIA DATA, AGGREGATION FOR COMMERCIAL VEHICLE DOES NOT MATCH WITH OICA, WE KEEP OICA DATA FOR 2015 ALSO FOR 2020
* Some values for 2020 are null, fill them with 2015 values
k_veh_stfr('trad_stfr',t,n)$(not k_veh_stfr('trad_stfr',t,n) and year(t) eq 2020) = valuein(2015, k_veh_stfr('trad_stfr',tt,n));
k_veh_stfr('trad_stfr','4','southafrica') = k_veh_stfr('trad_stfr','3','southafrica');
$offtext

parameter k_veh_edv_stfr(t,n)  'Number of electric freight in thousands of vehicles [thousands]' ;
$loaddc k_veh_edv_stfr
k_veh_edv_stfr(t,n)$(k_veh_edv_stfr(t,n) eq 0 and year(t) eq 2005) = 2 * valuein(2010, k_veh_edv_stfr(tt,n)) - valuein(2015, k_veh_edv_stfr(tt,n));
k_veh_stfr('edv_stfr_old',t,n) = k_veh_edv_stfr(t,n);

parameter k_veh_fcv_stfr(t,n)  'Number of fuel cell freight in thousands of vehicles [thousands]' ;
$loaddc k_veh_fcv_stfr
k_veh_stfr('fcv_stfr',t,n) = k_veh_edv_stfr(t,n);

*all empty values set to 1 car (1e-6 million until 2020)
k_veh_stfr(jfrt,t,n)$(year(t) le 2020 and k_veh_stfr(jfrt,t,n) le 0) = 1e-6;

parameter k_veh_total_stfr(t,n)  'Total number of freight in thousands of vehicles [thousands]' ;
k_veh_total_stfr(t,n) = sum(jfrt, k_veh_stfr(jfrt,t,n));

parameter stfr_factor(ssp) 'Multiplicative factor of road freight ownership growth [-]' ;
$loaddc stfr_factor

parameter km_demand_pv_stfr_2005(n) 'Freight kilometre demand per vehicle in 2005 [km/vehicle]';
$loaddc km_demand_pv_stfr_2005

parameter load_factor_stfr_2005(n)  'Freight vehicle load factor - N. of tons per vehicle in 2005 [tons/vehicle]';
$loaddc load_factor_stfr_2005

parameter inv_cost_frt(jfrt) 'Cost of purchase for traditional freight vehicles [US$2005/vehicle]';
$loaddc inv_cost_frt
* inv_cost_frt('trad_stfr') = 153750
* In line with https://www.durabakcompany.com/blogs/durabak/how-much-does-a-semi-truck-cost
* https://theicct.org/sites/default/files/publications/Zero-emission-freight-trucks_ICCT-white-paper_26092017_vF.pdf says in between 210000 and 90000$
parameter oem_frt(n) 'Freight vehicle O&M costs [$/million vehicles]';
$loaddc oem_frt

parameter fuel_cons_stfr_2005(jfrt,n) '2005 fuel consumption per freight vehicle [TWh/million vehicles)], i.e. [MWh/vehicle]';
$loaddc fuel_cons_stfr_2005

parameter fueleff_rate_stfr(t,n) 'Fuel efficiency improvement rate for freight vehicles';
fueleff_rate_stfr(t,n) = -0.22;
* Strong Fuel Efficiency Improvement (FEI) requires value of -0.22. See Bosetti and Longden (2012) for details.

parameter size_battery_freight(jfrt) 'Battery size of freight vehicles [kWh/vehicle]';
$loaddc size_battery_freight

* https://www.statista.com/statistics/1242838/eu-commercial-vehicles-charging-infrastructure-cost-per-vehicle-per-year/
* 5700 euros/vehicle/y for electric and 4000 for hydrogen, in 2030
* https://www.acea.auto/figure/interactive-map-truck-hydrogen-refuelling-stations-needed-in-europe-by-2025-and-2030-per-country/
* ACEA says 60000 H2 trucks will need at least 1000 HFS -> 1 every 60 trucks
parameter electric_station_cost_freight /3965/; # 2005$/vehicle

parameter hydrogen_station_cost_freight /2782/; # 2005$/vehicle

parameter ice_cost_stfr /101/ ; # 2005$/kw https://theicct.org/sites/default/files/publications/Zero-emission-freight-trucks_ICCT-white-paper_26092017_vF.pdf
parameter ice_size_stfr /373/ ; # https://www.internationaltrucks.com/trucks/lonestar-paper_26092017_vF.pdf, take 500 horsepower as reference and convert in kW (1 hp = 0.7457 kW)
parameter extra_cost_fc_stfr /31/ ; # 2005$/kw https://theicct.org/sites/default/files/publications/Zero-emission-freight-trucks_ICCT-white-paper_26092017_vF.pdf

parameter extra_cost_fc_stfr /8000/ ; # 2005$ for cost of BOP in MDV at 10000 systems per year (rounded) https://www.energy.gov/sites/prod/files/2018/08/f54/fcto-truck-workshop-2018-10-james.pdf

parameter size_fuelcell_freight(jfrt) 'fuelcell size of freight vehicles [kW/vehicle]';
size_fuelcell_freight('fcv_stfr') = 250 ;
*https://www.hydrogen.energy.gov/pdfs/progress17/v_e_5_james_2017.pdf says 160 but Hyundai already at 180 kW https://trucknbus.hyundai.com/global/en/products/truck/xcient-fuel-cell
* https://www.energy.gov/sites/prod/files/2018/08/f54/fcto-truck-workshop-2018-10-james.pdf confirming between 160 and 360 -> 250 kWh
* https://www.transportenvironment.org/wp-content/uploads/2021/07/20180725_T&E_Battery_Electric_Trucks_EU_FINAL.pdf says for BET 250 kWh

parameter  growth_func_stfr(jfrt) /
trad_stfr_old       0
trad_stfr_new       0
edv_stfr_old        1
edv_stfr_new        1
fcv_stfr            1
/;

parameter service_demand_stfr_valid(t,n) 'Total demand for LDV passenger travel [million pkm]';
$loaddc service_demand_stfr_valid
* linear extrapolation for missing data in 2005
service_demand_stfr_valid('1',n)$(not service_demand_stfr_valid('1',n) and service_demand_stfr_valid('2',n) * service_demand_stfr_valid('3',n)) = 2*service_demand_stfr_valid('2',n) - service_demand_stfr_valid('3',n);

$gdxin

scalar smooth_strfr / 1.124 /;
*numerical factor (1.124) has been derived by fitting the hybrid vehicle projections reported in IEA (2010)

* From IEA 'Future of truck' report energy from freight: 17 mb/day, from passengers: 23 mb/day
scalar share_stfr_in_transport;
share_stfr_in_transport = 17 / (23+17);
*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

stfr_total(t,n)$(year(t) le 2020)= k_veh_total_stfr(t,n)/1e3;
* 'Total number of freight vehicles [million]';
* https://iopscience.iop.org/article/10.1088/1742-6596/1486/7/072008/pdf
* Suggests a correlation: 1% increase in GDP -> 0.741 increase in road freight demand
loop((t,tm1)$(year(t) gt 2020 and pre(tm1,t)),
    stfr_total(t,n) = stfr_total(tm1,n)*(1+0.5*0.741*stfr_factor('%tra_baseline%')*max(0,((gdppc(t,n)/gdppc(tm1,n))-1)));
);

* From Rottoli et al, 2020, Coupling a Detailed Transport Model to the Integrated Assessment Model REMIND
* https://doi.org/10.1007/s10666-021-09760-y
* Indexed the constant term in t-1
load_factor_stfr(t,n) = load_factor_stfr_2005(n);

service_demand_stfr(tfirst,n) = load_factor_stfr_2005(n) * km_demand_pv_stfr_2005(n) * stfr_total(tfirst,n);
service_demand_stfr(tcalib,n)$((oecd(n) or sameas(n,'te')) and service_demand_stfr_valid(tcalib,n)) = service_demand_stfr_valid(tcalib,n);
loop((tm1,t)$pre(tm1,t),
    service_demand_stfr(t,n)$(service_demand_stfr(t,n) eq 0) = service_demand_stfr(tm1,n) * 
            ((ykali(t,n) / ykali(tm1,n)) ** 0.75);
);

* LDV total computation has issues, to much increasing in latest periods creates problems, would be best to simplify and clean the whole computation 
km_demand_stfr(t,n) = service_demand_stfr(t,n) / load_factor_stfr(t,n);
km_demand_pv_stfr(t,n) = service_demand_stfr(t,n) / (load_factor_stfr(t,n) * stfr_total(t,n));
km_demand_pv_deviation_stfr(t,n) = km_demand_pv_stfr(t,n) / km_demand_pv_stfr(tfirst,n);

fuel_efficiency_stfr(jfrt,t,n) = 1;
fuel_efficiency_stfr(jfrt,t,n) = (max((year(t)-2000)/5-1,1.4)**fueleff_rate_stfr(t,n));

fuel_cons_stfr(jfrt,t,n)$(not sameas(jfrt,'fcv_stfr')) = fuel_cons_stfr_2005(jfrt,n) * km_demand_pv_deviation_stfr(t,n) * fuel_efficiency_stfr(jfrt,t,n);
fuel_cons_stfr('fcv_stfr',t,n) = fuel_cons_stfr_2005('fcv_stfr',n) * km_demand_pv_stfr(t,n) * (tperiod(t)**fueleff_rate_stfr(t,n));

fuel_cons_stfr('trad_stfr_old',tcalib,n) = share_stfr_in_transport * (q_fen_valid('road_trans','oil',tcalib,n) + q_fen_valid('road_trans','trbiofuel',tcalib,n)) / (1e-3 * k_veh_stfr('trad_stfr_old',tcalib,n));
fuel_cons_stfr('trad_stfr_old',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, fuel_cons_stfr('trad_stfr_old',tt,n));

* fix fuel cons for new vehicles
fuel_cons_stfr('trad_stfr_new',tcalib,n) = fuel_cons_stfr('trad_stfr_old',tcalib,n);
fuel_cons_stfr('trad_stfr_new',tproj,n) = valuein(%last_year_calib%,fuel_cons_stfr('trad_stfr_new',tt,n)) * km_demand_pv_deviation_stfr(tproj,n) * fuel_efficiency_stfr('trad_stfr_new',tproj,n) / valuein(%last_year_calib%, km_demand_pv_deviation_stfr(tt,n) * fuel_efficiency_stfr('trad_stfr_new',tt,n));

fuel_cons_stfr('trad_stfr_old',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, fuel_cons_stfr('trad_stfr_old',tt,n));

fuel_cons_stfr('edv_stfr_old',tcalib,n) = (fuel_cons_stfr_2005('edv_stfr_old',n) * k_veh_stfr('edv_stfr_old',tcalib,n) / ((fuel_cons_2005('edv_old',n) * k_veh('edv_old',tcalib,n) + fuel_cons_stfr_2005('edv_stfr_old',n) * k_veh_stfr('edv_stfr_old',tcalib,n)))) * q_fen_valid('road_trans','electricity',tcalib,n) / (1e-3 * k_veh_stfr('trad_stfr_old',tcalib,n));
fuel_cons_stfr('edv_stfr_old',t,n)$(year(t) gt %last_year_calib%) = valuein(%last_year_calib%, fuel_cons_stfr('edv_stfr_old',tt,n));

oem(jfrt,t,n) = oem_frt(n)/1e12;

lifetime(jfrt,n) = 22; # lifetime of 22 years
delta_en(jfrt,t,n) = depreciation_rate(jfrt);

csi('oil',jfedfrt,t,n) = 1;
csi('trbiofuel',jfedfrt,t,n) = 1;
csi('advbiofuel',jfedfrt,t,n) = 1;
csi('rhc',jfedfrt,t,n) = 1;

*-------------------------------------------------------------------------------
$elseif %phase%=='vars'

K_EN.lo(jfrt,t,n) = 0;
* K_EN.up(jfrt,t,n) = stfr_total(t,n);
K_EN.up(jfrt,t,n) = 1e3 * stfr_total(t,n);

K_EN.fx('trad_stfr_old',tcalib,n) = k_veh_stfr('trad_stfr_old',tcalib,n) / 1000; #in millions of vehicles;
K_EN.fx('edv_stfr_old',tcalib,n) = k_veh_stfr('edv_stfr_old',tcalib,n) / 1000; #in millions of vehicles;
K_EN.fx('fcv_stfr',tcalib,n) = k_veh_stfr('fcv_stfr',tcalib,n) / 1000; #in millions of vehicles;

loop((tm1,t)$(pre(tm1,t) and tproj(t)),
    K_EN.fx('trad_stfr_old',t,n) = K_EN.l('trad_stfr_old',tm1,n) * (1 - delta_en('trad_stfr_old',t,n))**tlen(tm1);
    K_EN.fx('edv_stfr_old',t,n) = K_EN.l('edv_stfr_old',tm1,n) * (1 - delta_en('edv_stfr_old',t,n))**tlen(tm1);
);

K_EN.fx('trad_stfr_new',tcalib,n) = K_EN.lo('trad_stfr_new',tcalib,n); #in millions of vehicles;
K_EN.fx('edv_stfr_new',tcalib,n) = K_EN.lo('trad_stfr_new',tcalib,n); #in millions of vehicles;

I_EN.fx('trad_stfr_old',t,n)$(year(t) ge %last_year_calib%) = 0 ;
I_EN.fx('edv_stfr_old',t,n)$(year(t) ge %last_year_calib%) = 0 ;

* Allow disinvestments during calib to match statistics
I_EN.lo('trad_stfr_old',t,n)$(year(t) lt %last_year_calib%) = -1;
I_EN.lo('edv_stfr_old',t,n)$(year(t) lt %last_year_calib%) = -1;

* Assuming that you can at max replace half of the total fleet (average lifetime 10 years is reasonable) -> important to put a constraint on max number of cars
* K_EN.lo('trad_stfr',t,n)$(year(t) eq 2025) = K_EN.l('trad_stfr','4',n)/2;
* K_EN.lo('edv_stfr',t,n)$(year(t) eq 2025) =K_EN.l('edv_stfr','4',n)/2;
* K_EN.lo('fcv_stfr',t,n)$(year(t) eq 2025) = K_EN.l('fcv_stfr','4',n)/2;

* ev inferior to 7% of the park in 2025
* 7% is a dummy variable, find data
* K_EN.up('edv_stfr',t,n)$(year(t) eq 2025) = 0.07 * valuein(2025, stfr_total(tt,n));

* Disable neltrbiofuel when transport is activated
* Q_IN.fx('trbiofuel','neltrbiofuel',t,n) = 1e-12;

* all trbiofuel in priority toward cars
Q_IN.fx('trbiofuel','trad_stfr_old',tcalib,n) = max(0, 
        q_fen_valid('road_trans','trbiofuel',tcalib,n) - Q_IN.l('trbiofuel','trad_cars_old',tcalib,n));

MCOST_INV.lo(jfrt,t,n)$(not (sameas(jfrt,'trad_stfr_old') or sameas(jfrt,'trad_stfr_new'))) = 1e-5;
MCOST_INV.up(jfrt,t,n)$(not (sameas(jfrt,'trad_stfr_old') or sameas(jfrt,'trad_stfr_new'))) = 1e6;
MCOST_INV.fx(jfrt,t,n)$tcalib(t) = inv_cost_frt(jfrt)/(reg_discount_veh(n)*1e6);
MCOST_INV.fx(jfrt_invfix,t,n) = inv_cost_frt(jfrt_invfix)/(reg_discount_veh(n)*1e6);

*MCOST_INV.l(jfrt,t,n)$(not sameas (jfrt,'trad_stfr')) = (inv_cost_frt('trad_stfr')+size_battery_freight(jfrt)*MCOST_INV.l('battery',tfirst,n))/1e6;
$ontext
MCOST_INV.fx('edv_stfr',t,n)$(year(t) lt rd_time('battery','start')) = (inv_cost_frt('trad_stfr')*0.8+size_battery_freight('edv_stfr')*MCOST_INV.l('battery',t,n)*1.7)/1e6;
MCOST_INV.fx('fcv_stfr',t,n)$(year(t) lt rd_time('fuelcell','start')) = ((inv_cost_frt('trad_stfr')*0.8+size_battery_freight('fcv_stfr')*MCOST_INV.l('battery',t,n)*1.7+ size_fuelcell_freight('fcv_stfr')* MCOST_INV.l('fuelcell',t,n) + htank_cost_stfr))/1e6;
$offtext
*-------------------------------------------------------------------------------
$elseif %phase%=='policy'

Q_IN.fx('trbiofuel','trad_stfr_old',tfirst,n) = 1e-4;
Q_IN.fx('advbiofuel','trad_stfr_old',tfirst,n) = 1e-4;

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqnb_frtveh_%clt%
eqq_en_frtveh_%clt%
*eqk_constr_frt_%clt%
eqq_el_frtedv_%clt%
eqmcost_inv_edv_stfr_%clt%
eqmcost_inv_fcv_stfr_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

*-  Number of freight vehicles
eqnb_frtveh_%clt%(t,n)$(mapn_th('%clt%') and year(t) gt 2020)..
                sum(jfrt,K_EN(jfrt,t,n)) =e= stfr_total(t,n);

*-  Yearly fuel consumption of freight vehicles
eqq_en_frtveh_%clt%(jfrt,t,n)$(mapn_th('%clt%'))..
                Q_EN(jfrt,t,n) =e= fuel_cons_stfr(jfrt,t,n) * K_EN(jfrt,t,n);

*- Constraint to avoid sudden switches between technology since it's a linear model
*eqk_constr_frt_%clt%(jfrt,t,tp1,n)$(mapn_th1('%clt%') and year(t) gt 2020 and jfrt_new(jfrt))..
*    sum(jjfrt$(jfrt_same_motor(jfrt,jjfrt)), K_EN(jjfrt,tp1,n) - K_EN(jjfrt,t,n)) =l=  
*        1.124 * (1 - sum(jjfrt$(jfrt_same_motor(jfrt,jjfrt)),K_EN(jjfrt,t,n)) / stfr_total(t,n)) * 
*        sum(jjfrt$(jfrt_same_motor(jfrt,jjfrt)), K_EN(jjfrt,t,n));

*-  Electricity consumed by grid-connected electric freight vehicles (plg_hbd_stfr and edv_stfr)
eqq_el_frtedv_%clt%(jfrt,t,n)$(mapn_th('%clt%') and el_out(jfrt))..
    Q_EN(jfrt,t,n) =e= sum((ices_el,el_out)$sameas(el_out,jfrt), QEL_OUT(el_out,ices_el,t,n));

*-  Investment cost for electric drive vehicle
eqmcost_inv_edv_stfr_%clt%(t,n)$(mapn_th('%clt%') and year(t) gt 2020).. # and (year(t) ge rd_time('battery','start')))..
    MCOST_INV('edv_stfr_new',t,n) =e= (inv_cost_frt('edv_stfr_new') - size_battery_freight('edv_stfr_new') * MCOST_INV('battery','4',n) + size_battery_freight('edv_stfr_new') * MCOST_INV('battery', t ,n)  + electric_station_cost_freight) * 1e-6;

*-  Investment cost for fuel cell trucks
eqmcost_inv_fcv_stfr_%clt%(t,n)$(mapn_th('%clt%') and year(t) gt 2020).. # and (year(t) ge rd_time('fuelcell','start')))..
    MCOST_INV('fcv_stfr',t,n) =e= (inv_cost_frt('fcv_stfr') - size_battery_freight('fcv_stfr') * MCOST_INV('battery','4',n) + size_battery_freight('fcv_stfr') * MCOST_INV('battery',t,n) 
        - size_fuelcell_freight('fcv_stfr') * MCOST_INV('fuelcell','4',n) + size_fuelcell_freight('fcv_stfr') * MCOST_INV('fuelcell',t,n) + extra_cost_fc_stfr + htank_cost_stfr + hydrogen_station_cost_freight) * 1e-6;
*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Sets
jfrt
jfrt_inv

* Parameters
fuel_cons_stfr
fuel_cons_stfr_2005
fueleff_rate_stfr
growth_func_stfr
inv_cost_frt
km_demand_pv_stfr
km_demand_stfr
load_factor_stfr
oem_frt
service_demand_stfr
size_battery_freight
k_veh_stfr
k_veh_total_stfr
stfr_total

$endif



