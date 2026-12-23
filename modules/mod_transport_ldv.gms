*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_transport_ldv.gms
* Light-duty Vehicles for Personal Transport
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* Define the transport baseline
$setglobal tra_baseline %baseline%

*-------------------------------------------------------------------------------
$elseif %phase%=='sets'
set j            / trad_cars_new, trad_cars_old, edv_new, edv_old, fuelcell, fcv, battery, pt, ldv_oil, ldv_biomass/;
set jreal(j)     / trad_cars_new, trad_cars_old, edv_new, edv_old, fuelcell, fcv, battery /;
set jfed(jreal)  / trad_cars_new, trad_cars_old/;
set jinv(jreal)  / trad_cars_new, trad_cars_old, edv_new, edv_old, fcv /;
set rd(j)        / battery, fuelcell /;
set jrd(jreal)   / battery, fuelcell /;
set jfed_tr(jfed) / trad_cars_new, trad_cars_old /;

set jveh(jreal)    'Light Duty Vehicle technologies'
                 / trad_cars_new, trad_cars_old, edv_new, edv_old, fcv /;          
alias(jveh,jjveh)

set jfedveh(jfed)  'Light Duty Vehicle technologies with fuel feeding'
                 / trad_cars_new, trad_cars_old /;
set jveh_invfix(jveh) / trad_cars_new, trad_cars_old /;
set jveh_inv(jinv)    / trad_cars_new, trad_cars_old, edv_new, edv_old, fcv /;
set jveh_old(jveh) / edv_old, trad_cars_old /;
set jveh_new(jveh) / edv_new, trad_cars_new, fcv/;


set jveh_same_motor(jveh,jjveh) / 
    trad_cars_old.(trad_cars_old,trad_cars_new)
    trad_cars_new.(trad_cars_old,trad_cars_new)
    edv_old.(edv_old,edv_new)
    edv_new.(edv_old,edv_new)
    fcv.(fcv)
/;

set oge_ai_set   / c1*c5 /;
set krd_lo_set   / a, b, c /;

set map_j(j,jj) 'Relationships between Energy Technology Sectors' /
    en.pt
    pt.(trad_cars_old,trad_cars_new)
/;

set jmcost_inv(jreal) / trad_cars_old, trad_cars_new, edv_old, edv_new, battery, fcv, fuelcell  /;

set ldv_qact(fuel,jfed) 'mapping of activities for transport sectors' /
    oil.(trad_cars_old, trad_cars_new)
    trbiofuel.(trad_cars_old, trad_cars_new)
    advbiofuel.(trad_cars_old, trad_cars_new)
    rhc.(trad_cars_old, trad_cars_new)
    #h2.fcv
/;

jrd_lbd('battery') = yes;
jrd_lbd('fuelcell') = no; #only learning by researching

set jveh_rd(j);
jveh_rd(j)=yes$(cast(jveh(jreal),jreal,j) and rd(j));

set jveh_fed(jreal);
jveh_fed(jveh)=yes$(jfed(jveh));

set el_out /
    edv_old, edv_new
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

$gdxin '%datapath%data_mod_transport_ldv.gdx'

* 1) Vehicles, demand, consumption

parameter gdppc(t,n) 'GDP per capita [US$2005/person]';
parameter ldv_pthc(t,n) 'Specific number of light duty vehicles [vehicles/thousand capita]';
parameter ldv_total(t,n) 'Total number of light duty vehicles [million] FOR DEMAND';
parameter km_demand_ldv(t,n) 'LDV kilometre demand [million km]';
parameter service_demand_ldv(t,n) 'Total demand for LDV passenger travel [million pkm]';
parameter km_demand_pv_ldv(t,n) 'LDV kilometre demand per vehicle [km/vehicle]';
parameter km_demand_pv_deviation_ldv(t,n) 'Relative LDV kilometre demand wrt 2005';
parameter fuel_cons(jveh,t,n) 'Yearly fuel consumption per vehicle [TWh/million vehicles], i.e. [MWh/vehicle]';
parameter k_veh(jveh,t,n) 'Number of vehicles per type of fuel for each year [thousands]';
* parameter km_share_veh(jveh,t,n) 'Share of demand satisfied by each vehicles type of fuel for each year [%]';

* 2) Parameters loaded from data_mod_transport.gdx

parameter ai(oge_ai_set) 'Autonomous Increase';
$loaddc ai

parameter histo_up_battery_cost(t) 'Historical battery cost (2005-2020) and then upper bound battery cost [US$2005/kWh]';
$loaddc histo_up_battery_cost

parameter battery_leadrd(n) 'Countries leading in battery R&D';
$loaddc battery_leadrd

parameter histo_up_fuelcell_cost(t) 'Historical (2005-2020) and then upper bound fuelcell cost [US$2005/kW]';
$loaddc histo_up_fuelcell_cost

parameter fuelcell_leadrd(n) 'Countries leading in Fuel cell R&D';
$loaddc fuelcell_leadrd

parameter fuel_cons_2005(jveh,n) 'Initial yearly fuel consumption per vehicle [TWh/million vehicles], i.e. [MWh/vehicle]';
$loaddc fuel_cons_2005

parameter retail_prices(jveh,n) 'Cost of purchase for cars [US$2005/vehicle]';
$loaddc retail_prices

parameter k_veh_trad(t,n) 'Number of traditional vehicles in thousands of vehicles [thousands]';
$loaddc k_veh_trad
k_veh('trad_cars_old',tcalib,n)= k_veh_trad(tcalib,n);
* Fix inconsistencies

* Data from countries in Sub-Saharian Africa is missing for 2020
* We assume the value for 2015 also for 2020 to fix this
k_veh('trad_cars_old',t,'ssa')$(year(t) eq 2020) = 2 * valuein(2015, k_veh('trad_cars_old',tt,'ssa'))
                                                 - valuein(2010, k_veh('trad_cars_old',tt,'ssa'));

parameter k_veh_edv(t,n) 'Number of electric vehicles in thousands of vehicles [thousands]';
$loaddc k_veh_edv
k_veh('edv_old',t,n) = k_veh_edv(t,n);

*all empty values set to 1 car (1e-6 million until 2020)
k_veh(jveh,t,n)$(year(t) le 2020 and k_veh(jveh,t,n) le 0) = 1e-6;

parameter k_veh_total(t,n) 'Number of vehicles in total in thousands of vehicles [thousands]';
$loaddc k_veh_total
* Fix drop in ssa
k_veh_total(t,'ssa')$(year(t) eq 2020) = 2 * valuein(2015, k_veh_total(tt,'ssa'))
                                                        - valuein(2010, k_veh_total(tt,'ssa'));

parameter krd_lo_coeff(*);
$loaddc krd_lo_coeff

parameter glider_manufacture_cost(t) 'Cost of glider manufacture [US$2005/vehicle]';
$loaddc glider_manufacture_cost

parameter load_factor_ldv(t,n)  'LDV load factor - N. of persons per vehicle [persons/vehicle]';
$loaddc load_factor_ldv

parameter oem_veh(jveh,n) 'Vehicle O&M costs [$/million vehicles]';
$loaddc oem_veh

parameter oge(oge_ai_set) 'Ownership Growth Elasticity';
load_from_ssp(oge,'oge_ai_set',%tra_baseline%,mod_transport_ldv)

parameter pub_charger_costs(t) 'Cost of public charging station per each vehicle [US$2005/vehicle]';
$loaddc pub_charger_costs

parameter home_charger_costs(t) 'Cost of private charging station per each vehicle [US$2005/vehicle]';
$loaddc home_charger_costs

parameter travel_intensity_2005(n)  'Travel intensity in 2005 [km/US$2005]';
$loaddc travel_intensity_2005

* 3) Parameters written directly in the module

parameter reg_discount_veh(n) 'Regional discount for vehicle investment cost';
reg_discount_veh(n) = 1;

parameter size_battery(jveh) 'Size of battery [kWh]';
$loaddc size_battery

parameter size_fuelcell /80/; 
* 'fuelcell size [kW/vehicle]' https://www.hydrogen.energy.gov/pdfs/progress17/v_e_5_james_2017.pdf 

parameter extra_costs_fcv /18000/; 
* https://www.hydrogen.energy.gov/pdfs/progress17/v_e_5_james_2017.pdf 

parameter tank_cost(jveh);
tank_cost('fcv') = 2073; #$/tank # https://www.hydrogen.energy.gov/pdfs/review19/st100_james_2019_o.pdf
tank_cost('trad_cars_old') = 471; # $/tank # https://www.iseecars.com/articles/how-much-does-it-cost-to-replace-a-fuel-tank

parameter size_elmotor(jveh) ; # kW
size_elmotor('fcv') = 100 ; # https://www.toyota-europe.com/download/cms/euen/Toyota%20Mirai%20FCV_Posters_LR_tcm-11-564265.pdf
size_elmotor('edv_old') = 100 ; # https://www.nidec.com/en/technology/new_field/e-axle/
size_elmotor('edv_new') = 100 ;

parameter size_ice(jveh); #kW
size_ice('trad_cars_old') = 127 ; # https://www.autolist.com/guides/average-car-horsepower midsize car

* Hydrogen Fueling Station costs: average HFS: 1.9 million 2016$. Source: https://www.hydrogen.energy.gov/pdfs/21002-hydrogen-fueling-station-cost.pdf
* gdpdef_2005 = 87.504; gdpdef_2016 = 105.74 so 1.572 million 2005$
* https://theicct.org/sites/default/files/publications/Hydrogen-infrastructure-status-update_ICCT-briefing_04102017_vF.pdf 
* Shows infigure for a trend for future standards of 1 HFS per 1000 FCV
parameter hydrogen_station_cost /1572/; 

* 4) Postprocessed parameters

* Fuel efficiency

parameter fueleff_rate(t,n) 'Fuel efficiency improvement rate';
fueleff_rate(t,n) = -0.25;
parameter fueleff_rate_fcv(t,n);
fueleff_rate_fcv(t,n) = -0.25;

$ifthen.fr %tra_baseline% == 'ssp1'

fueleff_rate(t,n)$(year(t) ge 2015) = 3/2 * fueleff_rate(t,n);

$elseif.fr %tra_baseline% == 'ssp3'

fueleff_rate(t,n)$(year(t) ge 2015) = 4/5 * fueleff_rate(t,n);

$elseif.fr %tra_baseline% == 'ssp4'

fueleff_rate(t,oecd)$(year(t) ge 2015) = 3/2 * fueleff_rate(t,oecd);
fueleff_rate(t,non_oecd)$(year(t) ge 2015) = 4/5 * fueleff_rate(t,non_oecd);

$elseif.fr %tra_baseline% == 'ssp5'

fueleff_rate(t,n)$(year(t) ge 2015) = 4/5 * fueleff_rate(t,n);

$endif.fr


* Travel intensity

parameter travel_intensity(t,n) 'Travel intensity [km/US$2005]';
travel_intensity(t,n) = travel_intensity_2005(n);
* An evolution of the travel intensity might be envisioned, but for the moment it is kept constant over the century.

$ifthen.ti_bl %tra_baseline% == 'ssp1'

travel_intensity(t,n)$(year(t) ge 2015) = travel_intensity(t,n) * (1-((((year(t)-2000)/5)-2)*0.01));

$elseif.ti_bl %tra_baseline% == 'ssp3'

travel_intensity(t,n)$(year(t) ge 2015) = travel_intensity(t,n) * (1+((((year(t)-2000)/5)-2)*0.01));

$elseif.ti_bl %tra_baseline% == 'ssp4'

travel_intensity(t,n)$(year(t) ge 2015) = travel_intensity(t,n) * (1+((((year(t)-2000)/5)-2)*0.01));

$endif.ti_bl


* Batteries and fuel cells R&D

leadrd('battery',n) = yes$(battery_leadrd(n));
rd_coef('battery','a')    = 1;
rd_coef('battery','b')    = 0.85;
rd_coef('battery','c')    = 0;
rd_coef('battery','d')    = 0.15;
rd_coef('battery','lbr')  = -0.193;
rd_coef('battery','lbd')  = -0.160;
rd_coef('battery','wcum0') = 1.00243;
rd_cooperation('battery',clt) = no; 
rd_delta('battery') = 0.05;
rd_time('battery','gap') = 10; # years
rd_time('battery','start') = 2025; # changed because in 2020 we have historical data now

leadrd('fuelcell',n) = yes$(fuelcell_leadrd(n));
rd_coef('fuelcell','a')    = 1;
rd_coef('fuelcell','b')    = 0.85;    
rd_coef('fuelcell','c')    = 0;
rd_coef('fuelcell','d')    = 0.15;
rd_coef('fuelcell','lbr')  = -0.255;
rd_coef('fuelcell','wcum0') = 0.00017;
rd_cooperation('fuelcell',clt) = no; 
rd_coef('fuelcell','krd0_year') = 2010; # Changing it from 2015 to fix cost curve from learning
rd_delta('fuelcell') = 0.05;
rd_time('fuelcell','gap') = 10; # years
rd_time('fuelcell','start') = 2030;

$ifthen.lbr %tra_baseline% == 'ssp1'

rd_coef('battery','lbr') = 5/4 * rd_coef('battery','lbr');

$elseif.lbr %tra_baseline% == 'ssp3'

rd_coef('battery','lbr') = 2/3 * rd_coef('battery','lbr');

$elseif.lbr %tra_baseline% == 'ssp4'

rd_coef('battery','lbr') = 5/4 * rd_coef('battery','lbr');

$elseif.lbr %tra_baseline% == 'ssp5'

rd_coef('battery','lbr') = 2/3 * rd_coef('battery','lbr');

$endif.lbr

* Flags

parameter  growth_func_ldv(jveh) /
trad_cars_old       0
trad_cars_new       0
edv_old             1
edv_new             1
fcv                 1
/;

parameter  inv_constraint_ldv(jveh_inv) /
trad_cars_old       0
trad_cars_new       0
edv_old             1
edv_new             1
fcv                 1
/;


parameter service_demand_ldv_valid(t,n) 'Total demand for LDV passenger travel [million pkm]';
$loaddc service_demand_ldv_valid

$gdxin

scalar smooth_ldv / 1.25 /;

* From Rottoli et al, 2020, Coupling a Detailed Transport Model to the Integrated Assessment Model REMIND
* https://doi.org/10.1007/s10666-021-09760-y
* Indexed the constant term in t-1
parameter ldv_income_elast(t,n);
ldv_income_elast(t,n) = 1 + (0.4 - 1) / (1 + exp(- 0.001 * (gdppc_kali(t,n) - (12500 - 1000) / 2))); # inflexion point in the middle between low-income and high-income countries
service_demand_ldv(tfirst,n) = load_factor_ldv(tfirst,n) * travel_intensity_2005(n) *(ykali(tfirst,n)*1e12)/1e6;
service_demand_ldv(tcalib,n)$(oecd(n) and service_demand_ldv_valid(tcalib,n) gt 0) = service_demand_ldv_valid(tcalib,n);

loop((tm1,t)$(pre(tm1,t)),
    service_demand_ldv(t,n)$(service_demand_ldv(t,n) eq 0) = service_demand_ldv(tm1,n) * 
                    ((gdppc_kali(t,n) / gdppc_kali(tm1,n)) ** ldv_income_elast(t,n)) *
                    (l(t,n) / l(tm1,n));
);



* From IEA 'Future of truck' report energy from freight: 17 mb/day, from passengers: 23 mb/day
scalar share_pass_in_transport;
share_pass_in_transport = 23/(23+17)

* Blend of biofuel and petroleum in passenger and freight transport
parameter tra_fuel_blend(n);

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

tra_fuel_blend(n) = valuein(%last_year_calib%, q_fen_valid('road_trans','trbiofuel',tt,n) / q_fen_valid('road_trans','oil',tt,n));

krd0('battery',n) = sum(nn,krd0('en',nn))*0.0141*0.076923077;       #for all regions exact number	0.000128083315512699
krd0('fuelcell',n) = 0.000058;
wkrd0('fuelcell') = 0.0003;

* 1) Calculation of the number of vehicles

* Calculate GDP per capita [$/capita]
gdppc(t,n) = ykali(t,n) * 1e6 / l(t,n);

* Calculate light duty vehicles per thousand capita for calibration period
* Using total vehicle stock divided by population
ldv_pthc(tcalib,n) = k_veh_total(tcalib,n) / l(tcalib,n);

* Project future light duty vehicle ownership based on GDP per capita growth
* Uses different ownership growth elasticities (OGE) and autonomous increase (AI) rates
* depending on income level and current vehicle ownership
* Reference: Vehicle ownership-GDP relationship from https://dergipark.org.tr/tr/download/article-file/645731
loop((tm1,t,n)$(pre(tm1,t) and tproj(t)),
    # For low income countries (GDP per capita <= $5000)
    if(gdppc(t,n) le 5000,
        ldv_pthc(t,n) = ldv_pthc(tm1,n)*(1+(gdppc(t,n)/gdppc(tm1,n)-1)*oge('c1'))+ai('c1');
    # For higher income countries, use different elasticities based on current ownership levels    
    else
        # Low ownership (<300 vehicles per 1000 people) - highest elasticity
        ldv_pthc(t,n)$(ldv_pthc(tm1,n) le 300) = ldv_pthc(tm1,n)*(1+(gdppc(t,n)/gdppc(tm1,n)-1)*oge('c2'))+ai('c2');
        # Medium-low ownership (300-500 vehicles per 1000 people)
        ldv_pthc(t,n)$(ldv_pthc(tm1,n) gt 300 and ldv_pthc(tm1,n) le 500) = ldv_pthc(tm1,n)*(1+(gdppc(t,n)/gdppc(tm1,n)-1)*oge('c3'))+ai('c3');
        # Medium-high ownership (500-600 vehicles per 1000 people)
        ldv_pthc(t,n)$(ldv_pthc(tm1,n) gt 500 and ldv_pthc(tm1,n) le 600) = ldv_pthc(tm1,n)*(1+(gdppc(t,n)/gdppc(tm1,n)-1)*oge('c4'))+ai('c4');
        # High ownership (>600 vehicles per 1000 people) - lowest elasticity
        ldv_pthc(t,n)$(ldv_pthc(tm1,n) gt 600) = ldv_pthc(tm1,n)*(1+(gdppc(t,n)/gdppc(tm1,n)-1)*oge('c5'))+ai('c5');
    );
);

* Calculate total light duty vehicle stock [million vehicles]
* Convert from vehicles per 1000 capita to million vehicles
ldv_total(t,n) = ldv_pthc(t,n) * l(t,n) * 1e-3;

#LDV total computation has issues, too much increasing in latest periods creates problems, would be best to simplify and clean the whole computation 

* 2) Calculation of demand and consumption

km_demand_ldv(t,n) = service_demand_ldv(t,n) / load_factor_ldv(t,n);
km_demand_pv_ldv(t,n) = km_demand_ldv(t,n)/ldv_total(t,n);
km_demand_pv_deviation_ldv(t,n) = km_demand_pv_ldv(t,n)/km_demand_pv_ldv(tfirst,n);

fuel_cons(jveh,tfirst,n)$(not sameas(jveh, 'trad_cars_old')) = fuel_cons_2005(jveh,n);
fuel_cons(jveh,t,n)$((not sameas(jveh, 'trad_cars_old')) and year(t) ge 2010) = fuel_cons_2005(jveh,n) * km_demand_pv_deviation_ldv(t,n) * (max((tperiod(t)-1),1.4)**fueleff_rate(t,n));

fuel_cons('fcv',t,n) = fuel_cons_2005('fcv',n)* km_demand_pv_ldv(t,n) * (max((tperiod(t)-1),1.4)**fueleff_rate(t,n));

* set fuel cons of old technologies to match historical values
fuel_cons('trad_cars_old',tcalib,n) = share_pass_in_transport * (q_fen_valid('road_trans','oil',tcalib,n) + q_fen_valid('road_trans','trbiofuel',tcalib,n)) / (1e-3 * k_veh('trad_cars_old',tcalib,n));
fuel_cons('trad_cars_old',t,n)$tproj(t) = valuein(%last_year_calib%, fuel_cons('trad_cars_old',tt,n));

fuel_cons('edv_old',tcalib,n) = (fuel_cons_2005('edv_old',n) * k_veh('edv_old',tcalib,n) / ((fuel_cons_2005('edv_old',n) * k_veh('edv_old',tcalib,n) + fuel_cons_stfr_2005('edv_stfr_old',n) * k_veh_stfr('edv_stfr_old',tcalib,n)))) * (q_fen_valid('road_trans','electricity',tcalib,n)) / (1e-3 * k_veh('edv_old',tcalib,n));
fuel_cons('edv_old',t,n)$tproj(t) = valuein(%last_year_calib%, fuel_cons('edv_old',tt,n));

* The expression max((tperiod(t)-1),1.4) is needed to recalibrate the 2010 data.

* 3) Other parameters

oem(jveh,t,n) = oem_veh(jveh,n)/1e12; # oem in T$/million vehicles-year

lifetime(jveh,n) = 20; # lifetime of 22 years
* lifetime of 20 years is reasonable for Europe, for simplicity assumed for every car
* https://etrr.springeropen.com/articles/10.1186/s12544-020-00464-0 
delta_en(jveh,t,n) = depreciation_rate(jveh);

csi('oil',jfedveh,t,n) = 1;
csi('trbiofuel',jfedveh,t,n) = 1;
csi('advbiofuel',jfedveh,t,n) = 1;
csi('rhc',jfedveh,t,n) = 1;

mcost_inv0(jveh,t,n) = retail_prices(jveh,n)/(reg_discount_veh(n)*1e6);
*-------------------------------------------------------------------------------
$elseif %phase%=='vars'


variable EFF_FC(t,n) 'energy efficiency of fuel cells' ;
EFF_FC.fx(t,n) $(year(t) le 2025) = 0.75 ;
EFF_FC.fx(t,n) $(year(t) ge 2025 and year(t) le 2050) = 0.85 ;
EFF_FC.fx(t,n) $(year(t) ge 2050) = 0.90 ;

variable ELMOTOR_COST(t) '$/kw' ;
ELMOTOR_COST.fx(t) $(year(t) le 2010) = 243 ;
*ELMOTOR_COST.fx(t) $(year(t) ge 2010 and year(t) le 2030) = 80 ;
*ELMOTOR_COST.fx(t) $(year(t) ge 2030 and year(t) le 2050) = 62 ;
*ELMOTOR_COST.fx(t) $(year(t) ge 2050) = 32 ;
ELMOTOR_COST.fx(t) $(year(t) ge 2010 and year(t) le 2030) = 40 ;
ELMOTOR_COST.fx(t) $(year(t) ge 2030 and year(t) le 2050) = 31 ;
ELMOTOR_COST.fx(t) $(year(t) ge 2050) = 23 ;

variable QTOT_VEH(siter,t,n) 'Total energy from private vehicles' ;

* 1) Vehicles

K_EN.lo(jveh,t,n) = 0;
K_EN.up(jveh,t,n) = 1e3 * ldv_total(t,n);

K_EN.fx('trad_cars_old',tcalib,n) = k_veh('trad_cars_old',tcalib,n)/1e3; #in millions of vehicles
K_EN.fx('edv_old',tcalib,n) = k_veh('edv_old',tcalib,n)/1e3; #in millions of vehicles

loop((tm1,t)$(pre(tm1,t) and tproj(t)),
    K_EN.fx('trad_cars_old',t,n) = K_EN.l('trad_cars_old',tm1,n) * (1 - delta_en('trad_cars_old',t,n))**tlen(tm1);
    K_EN.fx('edv_old',t,n) = K_EN.l('edv_old',tm1,n) * (1 - delta_en('edv_old',t,n))**tlen(tm1);
);

K_EN.fx('trad_cars_new',tcalib,n) = 0;
K_EN.fx('edv_new',tcalib,n) = 0;
K_EN.fx('fcv',tcalib,n) = k_veh('fcv',tcalib,n)/1e3; #in millions of vehicles

* Assuming that you can at max replace half of the total fleet (average lifetime 10 years is reasonable) -> important to put a constraint on max number of cars
* K_EN.lo('trad_cars_new',t,n)$(year(t) eq 2025) = K_EN.l('trad_cars_old','4',n)/2;
* K_EN.lo('edv_new',t,n)$(year(t) eq 2025) = K_EN.l('edv_old','4',n)/2;
* K_EN.lo('fcv',t,n)$(year(t) eq 2025) = K_EN.l('fcv','4',n)/2;

I_EN.fx('trad_cars_old',t,n)$(year(t) ge %last_year_calib%) = 0 ;
I_EN.fx('edv_old',t,n)$(year(t) ge %last_year_calib%) = 0 ;
I_EN.lo(jveh_inv,t,n) = 0;

MCOST_INV.lo(jveh,t,n)$(not sameas(jveh,'trad_cars_old') and sameas(jveh,'trad_cars_new')) = 1e-5;
MCOST_INV.up(jveh,t,n)$(not sameas(jveh,'trad_cars_old') and sameas(jveh,'trad_cars_new') and not sameas(jveh,'fcv')) = (retail_prices('trad_cars_old',n) + 
                                                         5 * size_battery(jveh) * histo_up_battery_cost(tfirst) + 10000) * 1e-6;

* Allow disinvestments in traditional vehicles to match historical data
loop((t,tp1)$(pre(t,tp1) and tcalib(tp1)),
    I_EN.lo('trad_cars_old',t,n) = min(0,MCOST_INV.l('trad_cars_old',t,n) * (K_EN.l('trad_cars_old',tp1,n) - K_EN.l('trad_cars_old',t,n)));
);

MCOST_INV.fx(jveh_invfix,t,n) = retail_prices(jveh_invfix,n)/(reg_discount_veh(n)*1e6);
MCOST_INV.fx(jveh,t,n)$(year(t) le 2020) = retail_prices(jveh,n)/(reg_discount_veh(n)*1e6);

*fix biofuel to statistics during calib
Q_IN.fx('trbiofuel','trad_cars_old',tcalib,n) = min(
                                max(1e-2, q_fen_valid('road_trans','trbiofuel',tcalib,n)),
                                fuel_cons('trad_cars_old',tcalib,n) * k_veh('trad_cars_old',tcalib,n) / 1e3
                                );

* Disable neltrbiofuel when transport is activated
Q_IN.fx('trbiofuel','neltrbiofuel',t,n) = 1e-12;

* 2) Batteries, R&D

K_RD.fx('battery',t,n)$(tfirst(t) and (not tfix(t))) = krd0('battery',n);
K_RD.lo('battery',t,n)$((not tfix(t)) and (year(t) ge 2010)) = krd0('battery',n)*(krd_lo_coeff('a')*exp(krd_lo_coeff('b')*exp(krd_lo_coeff('c')*((year(t)-2000)/5))));
K_EN.fx('battery',t,n) = 0;
Q_EN.fx('battery',t,n) = 0;
*$ontext
K_RD.fx('fuelcell',t,n)$(tfirst(t) and (not tfix(t))) = krd0('fuelcell',n);
K_RD.lo('fuelcell',t,n)$((not tfix(t)) and (year(t) ge 2010)) = krd0('fuelcell',n)*(krd_lo_coeff('a')*exp(krd_lo_coeff('b')*exp(krd_lo_coeff('c')*((year(t)-2000)/5))));
K_EN.fx('fuelcell',t,n) = 0;
Q_EN.fx('fuelcell',t,n) = 0;
*$offtext
MCOST_INV.up('battery',t,n)$(not tfix(t)) = histo_up_battery_cost(tfirst);
MCOST_INV.fx('battery',t,n)$((not tfix(t)) and (year(t) lt rd_time('battery','start'))) = histo_up_battery_cost(t);
MCOST_INV.up('fuelcell',t,n)$(not tfix(t)) = histo_up_fuelcell_cost(tfirst);
MCOST_INV.fx('fuelcell',t,n)$((not tfix(t)) and (year(t) lt rd_time('fuelcell','start'))) = histo_up_fuelcell_cost(t);

*-------------------------------------------------------------------------------
$elseif %phase%=='eql'

eqnb_veh_%clt%
eqq_en_veh_%clt%
*eqk_constr_%clt%
eqq_el_edv_%clt%
eqmcost_inv_edv_%clt%
eqmcost_inv_fcv_%clt%
eqblend_transport_%clt%

*-------------------------------------------------------------------------------
$elseif %phase%=='eqs'

*- Number of light duty vehicles
eqnb_veh_%clt%(t,n)$(mapn_th('%clt%') and tproj(t))..
    sum(jveh,K_EN(jveh,t,n)) =e= ldv_total(t,n);

*- Yearly energy demand of vehicles
eqq_en_veh_%clt%(jveh,t,n)$(mapn_th('%clt%'))..
    Q_EN(jveh,t,n) =e= fuel_cons(jveh,t,n) * K_EN(jveh,t,n);

*- Constraint to avoid sudden switches between technology since it's a linear model
*eqk_constr_%clt%(jveh,t,tp1,n)$(mapn_th1('%clt%') and year(t) gt 2020 and jveh_new(jveh))..
*    sum(jjveh$(jveh_same_motor(jveh,jjveh)), K_EN(jjveh,tp1,n) - K_EN(jjveh,t,n)) =l=  
*        1.124 * (1 - sum(jjveh$(jveh_same_motor(jveh,jjveh)), K_EN(jjveh,t,n)) / ldv_total(t,n)) * 
*        sum(jjveh$(jveh_same_motor(jveh,jjveh)), K_EN(jjveh,t,n));

*-  Electricity consumed by grid-connected electric vehicles
eqq_el_edv_%clt%(jveh,t,n)$(mapn_th('%clt%') and el_out(jveh))..
    Q_EN(jveh,t,n)  =e= sum((ices_el,el_out)$sameas(el_out,jveh),QEL_OUT(el_out,ices_el,t,n));

*- Investment cost for electric drive vehicles
eqmcost_inv_edv_%clt%(t,n)$(mapn_th('%clt%') and tproj(t))..
    MCOST_INV('edv_new',t,n) =e= (glider_manufacture_cost(t) + size_battery('edv_new') * MCOST_INV('battery',t,n) + ELMOTOR_COST(t)*size_elmotor('edv_new') + pub_charger_costs(t) + home_charger_costs(t))/(1e6*reg_discount_veh(n));

*- Investment cost for fuel cell vehicles
eqmcost_inv_fcv_%clt%(t,n)$(mapn_th('%clt%') and tproj(t))..
    MCOST_INV('fcv',t,n) =e= (glider_manufacture_cost(t) + size_battery('fcv') * MCOST_INV('battery',t,n) + size_fuelcell * MCOST_INV('fuelcell',t,n) +tank_cost('fcv') + ELMOTOR_COST(t)*size_elmotor('fcv')+hydrogen_station_cost + extra_costs_fcv)/(1e6*reg_discount_veh(n));

eqblend_transport_%clt%(t,n)$(mapn_th('%clt%') and tproj(t)) ..
    sum(jfed$(jveh(jfed) or jfrt(jfed)), Q_IN('trbiofuel',jfed,t,n) + Q_IN('advbiofuel',jfed,t,n) + Q_IN('rhc',jfed,t,n)) =g=
        tra_fuel_blend(n) * sum(jfed$(jveh(jfed) or jfrt(jfed)), Q_IN('oil',jfed,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='before_solve'

loop((t,tp1)$(pre(t,tp1)),
           wcum('battery',tp1) = sum(n,(div0(I_EN.l('edv_new',t,n) + I_EN.l('edv_old',t,n),MCOST_INV.l('edv_new',t,n)) + div0(I_EN.l('edv_stfr_new',t,n) + I_EN.l('edv_stfr_old',t,n),MCOST_INV.l('edv_stfr_new',t,n))) * tlen(t)) + wcum('battery',t)
);

$ifthen.cr set rd_myopic_iter

if(ord(siter) le 3,

K_EN.l('edv_new',t,n)$(tnofirst(t) and not tfix(t)) = 1e-4;
K_EN.l('fcv',t,n)$(tnofirst(t) and not tfix(t)) = 1e-4;
Q_EN.l('edv_new',t,n)$(tnofirst(t) and not tfix(t)) = 1e-4;
Q_EN.l('fcv',t,n)$(tnofirst(t) and not tfix(t)) = 1e-4;
QEL_OUT.l('edv_new',ices_el,t,n)$(not tfix(t)) = 1e-7;

);

$endif.cr

loop((t,tp1)$(pre(t,tp1)),
           wcum('fuelcell',tp1) = sum(n, div0(I_EN.l('fcv',t,n), MCOST_INV.l('fcv',t,n))
                                       + div0(I_EN.l('fcv_stfr',t,n), MCOST_INV.l('fcv_stfr',t,n))
                                  ) * tlen(t) + wcum('fcv',t)
);

*-------------------------------------------------------------------------------
$elseif %phase%=='after_solve'

QTOT_VEH.l(siter,t,n) = sum(jveh,Q_EN.l(jveh,t,n));

*-------------------------------------------------------------------------------
$elseif %phase%=='summary_report'

parameter transp_world_ldv_fleet(jveh,t);
parameter transp_ldv_ice_feeding(fuel,jfedveh,t,n);
parameter transp_world_ldv_ice_feeding(fuel,jfedveh,t);
parameter transp_ldv_biofuel_feed_share(jfedveh,t,n);
parameter co2_transport(t,n);

transp_world_ldv_fleet(jveh,t) = sum(n, K_EN.l(jveh,t,n));
transp_ldv_ice_feeding(fuel,jfedveh,t,n) = Q_IN.l(fuel,jfedveh,t,n);
transp_world_ldv_ice_feeding(fuel,jfedveh,t) = sum(n, Q_IN.l(fuel,jfedveh,t,n));
transp_ldv_biofuel_feed_share(jfedveh,t,n) = (Q_IN.l('trbiofuel',jfedveh,t,n) + Q_IN.l('advbiofuel',jfedveh,t,n))/(Q_IN.l('oil',jfedveh,t,n) + Q_IN.l('trbiofuel',jfedveh,t,n)+Q_IN.l('advbiofuel',jfedveh,t,n));

co2_transport(t,n) = sum((fuel,jfed)$(csi(fuel,jfed,t,n) and (jveh(jfed) or jfrt(jfed))),Q_IN.l(fuel,jfed,t,n)*emi_st(fuel)*emi_sys('co2_ffi',t,n));

$elseif %phase%=='gdx_items'

* Sets
jveh
jveh_inv
jveh_invfix
jfedveh

* Parameters
ai
histo_up_battery_cost
histo_up_fuelcell_cost
fuel_cons
fuel_cons_2005
fueleff_rate
gdppc
growth_func_ldv
inv_constraint_ldv
km_demand_ldv
km_demand_pv_deviation_ldv
km_demand_pv_ldv
krd_lo_coeff
ldv_pthc
k_veh
k_veh_total
load_factor_ldv
* max_biofuel_feed_share -> looks like it's not being used anywhere
oem_veh
oge
reg_discount_veh
service_demand_ldv
size_battery
transp_ldv_biofuel_feed_share
transp_ldv_ice_feeding
transp_world_ldv_fleet
transp_world_ldv_ice_feeding
travel_intensity
travel_intensity_2005
co2_transport
size_ice
size_elmotor
tank_cost
pub_charger_costs
home_charger_costs
glider_manufacture_cost
ldv_total
EFF_FC
ELMOTOR_COST
QTOT_VEH

$endif
