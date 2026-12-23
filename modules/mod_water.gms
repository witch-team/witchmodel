*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_water.gms
* MOD_WATER: creation of a new module dedicated to water withdrawal and consumption in the electric
* sector (cooling demand), introducing coefficients for each technology and fuel.
*-------------------------------------------------------------------------------

$ifthen %phase%=='conf'

* selecting the cooling shares
$setglobal water_cool_share 'kyle_frozen'
*$setglobal water_cool_share 'kyle_new_old'

* selecting the way to calculate water demand: net electricity/considering efficiency
*$setglobal water_method 'efficiency'
*$setglobal method 'net_elec'
$setglobal method 'efficiency_usa_2005'

* selecting zero/not-zero consumption for hydro
*$setglobal water_no_hydro_cons

set conf /
  'mod_water'.'enabled'
/;


*-------------------------------------------------------------------------------
$elseif %phase%=='sets'

* technologies with excess heat
set jexc(jreal)            / elpc_new, elpc_old, elpb_new, elpb_old, elcigcc, elpc_ccs, elpc_oxy, elbigcc,
                             eloil_new, eloil_old, elgastr_new, elgastr_old, elgasccs,
                             elnuclear_new, elnuclear_old
                             /;

* technologies without excess heat
set jnet(jreal)            / elhydro_new, elhydro_old, elwindon, elwindoff, elpv, elcsp /;

* cooling systems
set cool_type              / once, wet, pond, dry, sea /;
set cool_fresh(cool_type)  / once, wet, pond, dry /;

* data type
set data_type              / min, med, max /;

* fuels for which data about water are specified in kyle and davies for cooling shares
set fwat_kyle              / coal, fossbio, gas, nuclear /;

* fuels for which data about water are specified in macknick for cooling shares
set jexc_mack(j)           / elpc, elcigcc, elpc_ccs, elpc_oxy, elpb, elbigcc, eloil, elgastr, elgasccs, elnuclear /;

set jexc_new(jexc) 'New energy technologies'  / elpc_new, eloil_new, elgastr_new, elgasccs, elcigcc, elpc_ccs, elpc_oxy, elbigcc, elpb_new, elnuclear_new
    /;
set jexc_old(jexc) 'Old energy technologies'  / elpc_old, elpb_old, elnuclear_old, eloil_old, elgastr_old /;

set jexc_ccs(jexc) 'Electrical Actual Energy Technology Sectors with CCS' / elcigcc, elbigcc, elgasccs, elpc_ccs, elpc_oxy/;

* mapping between fuels in kyle and jexc
set map_jexc_kyle(jexc,fwat_kyle) 'Mapping between fuels in kyle and jexc'
    / (elpc_new,elpc_old,elcigcc,elpc_ccs,elpc_oxy).coal
      (elpb_new,elpb_old,elbigcc,eloil_new,eloil_old).fossbio
      (elgastr_new,elgastr_old,elgasccs).gas
      (elnuclear_new,elnuclear_old).nuclear
    /;

* mapping between jexc and fuels in WITCH (to link csi_jexc to csi)
set map_jexc_fuel(jexc,fuel) 'Mapping between jexc and fuels in WITCH'
    / (elpc_new,elpc_old,elcigcc,elpc_ccs,elpc_oxy).coal
      (elpb_new,elpb_old,elbigcc).solidbio
      (eloil_new,eloil_old).oil
      (elgastr_new,elgastr_old,elgasccs).gas
      (elnuclear_new,elnuclear_old).uranium
    /;


*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'


$gdxin '%datapath%data_mod_water'

parameter with_net_jexc(jexc, data_type, cool_type) 'Water withdrawal/net electricity for technologies with excess heat from Macknick [m3/MWh]';
$load with_net_jexc

parameter with_jnet(jnet, data_type) 'Water withdrawal/net electricity for technologies without excess heat [m3/MWh]';
$loaddc with_jnet

parameter cons_net_jexc(jexc, data_type, cool_type) 'Water consumption/net electricity for technologies with excess heat from Macknick [m3/MWh]';
$load cons_net_jexc

parameter cons_jnet(jnet, data_type) 'Water consumption/net electricity for technologies without excess heat, hydroelectric has non-zero consumption [m3/MWh]';
$loaddc cons_jnet

parameter data_kyle_2005(n,fwat_kyle,cool_type) 'Cooling shares provided by Kyle for 2005 - no detail for sea and pond [%]';
$loaddc data_kyle_2005

parameter data_kyle_future(n,fwat_kyle,cool_type) 'Cooling shares provided by Kyle for "future" years - no detail for sea and pond [%]';
$loaddc data_kyle_future

parameter sea_share_once_2005(n) 'Share of seawater in once-through systems provided by Kyle for 2005 [%]';
$loaddc sea_share_once_2005

parameter sea_share_once_future(n) 'Share of seawater in once-through systems provided by Kyle for "future" years [%]';
$loaddc sea_share_once_future

parameter losses(jexc) 'Stack losses and other losses (except condenser)';
$load losses

parameter csi_jexc_nuke(jexc_mack,t) 'Thermal efficiency for technologies with excess heat [TWh/TWh]';
$loaddc csi_jexc_nuke

parameter csi_jexc_usa_2005(jexc) 'Thermal efficiency for technologies with excess heat referring to usa and 2005[TWh/TWh]';
$load csi_jexc_usa_2005

$gdxin


$if set water_no_hydro_cons cons_jnet(jnet,data_type)$(sameas(jnet,'elhydro_old') or sameas(jnet,'elhydro_new')) = 0;

csi_jexc_nuke(jexc_mack,t)$(year(t) ge 2060) = valuein(2055, csi_jexc_nuke(jexc_mack,tt));

parameter csi_jexc(jexc,t,n) 'Thermal efficiency for technologies with excess heat over time [TWh/TWh]';
* should be enough the ones put in compute_data, right?
*csi_jexc('elpc_new',t,n) = csi('coal','elpc_new',t,n);
*csi_jexc('elpc_old',t,n) = csi('coal','elpc_old',t,n);
*csi_jexc('elcigcc',t,n) = csi('coal','elcigcc',t,n);
*csi_jexc('elpb_new',t,n) = csi('solidbio','elpb_new',t,n);
*csi_jexc('elpb_old',t,n) = csi('solidbio','elpb_old',t,n);
*csi_jexc('elbigcc',t,n) = csi('solidbio','elbigcc',t,n);
*csi_jexc('eloil_new',t,n) = csi('oil','eloil_new',t,n);
*csi_jexc('eloil_old',t,n) = csi('oil','eloil_old',t,n);
*csi_jexc('elgastr_new',t,n) = csi('gas','elgastr_new',t,n);
*csi_jexc('elgastr_old',t,n) = csi('gas','elgastr_old',t,n);
*csi_jexc('elgasccs',t,n) = csi('gas','elgasccs',t,n);

parameter cool_share_kyle_fuel_2005(n,fwat_kyle,cool_type)   'Cooling shares from Kyle - detail on seawater and pond [%]';
parameter cool_share_kyle_fuel_future(n,fwat_kyle,cool_type) 'Cooling shares from Kyle - detail on seawater and pond [%]';
parameter cool_share_kyle_jexc_2005(n,jexc,cool_type)        'Cooling share from Kyle for 2005 - detail on jexc [%]';
parameter cool_share_kyle_jexc_future(n,jexc,cool_type)      'Cooling share from Kyle for "future" - detail on jexc [%]';
parameter cool_share_kyle_jexc(n,jexc,cool_type)             'Cooling shares from Kyle - 2005 for old technologies, future for new ones [%]';
parameter cool_share(t,n,jexc,cool_type)                     'Cooling share chosen to calculate water demand [%]';

parameter net2waste_gen(jexc,t,n)                            'Equal to 1 in the net electricity method';
parameter net2waste_coeff(jexc,n)                            'Equal to 1 in the net electricity method';

parameter water_with_jnet(t,n,jnet,data_type)                'Freshwater withdrawal for technologies without excess heat [km3/year]';
parameter water_with_jexc_fresh(t,n,jexc,data_type)          'Freshwater withdrawal for technologies with excess heat [km3/year]';
parameter water_with_jexc_sea(t,n,jexc,data_type)            'Seawater withdrawal for technologies with excess heat [km3/year]';
parameter water_with_jexc_tot(t,n,jexc,data_type)            'Total freshwater + seawater withdrawal for technologies with excess heat [km3/year]';
parameter water_with_tot_fresh(t,n,data_type)                'Total freshwater withdrawal (jnet+jexc) [km3/year]';
parameter water_with_tot(t,n,data_type)                      'Total freshwater + seawater withdrawal [km3/year]';

parameter water_cons_jnet(t,n,jnet,data_type)                'Freshwater consumption for technologies without excess heat, non-zero consumption for hydro [km3/year]';
parameter water_cons_jexc_fresh(t,n,jexc,data_type)          'Freshwater consumption for technologies with excess heat [km3/year]';
parameter water_cons_jexc_sea(t,n,jexc,data_type)            'Seawater consumption for technologies with excess heat [km3/year]';
parameter water_cons_jexc_tot(t,n,jexc,data_type)            'Total freshwater + seawater consumption for technologies with excess heat [km3/year]';
parameter water_cons_tot_fresh(t,n,data_type)                'Total freshwater consumption (jnet+jexc) [km3/year]';
parameter water_cons_tot(t,n,data_type)                      'Total freshwater + seawater consumption [km3/year]';


* conversion factors
scalar MWhtoTWh /1e6/;
scalar m3tokm3  /1e-9/;

*-------------------------------------------------------------------------------
$elseif %phase%=='compute_data'

*mapping between jexc and fuels in WITCH

csi_jexc('elpc_new',t,n) = csi('coal','elpc_new',t,n);
csi_jexc('elpc_old',t,n) = csi('coal','elpc_old',t,n);
csi_jexc('elcigcc',t,n) = csi('coal','elcigcc',t,n);
csi_jexc('elpc_ccs',t,n) = csi('coal','elpc_ccs',t,n);
csi_jexc('elpc_oxy',t,n) = csi('coal','elpc_oxy',t,n);
csi_jexc('elpb_new',t,n) = csi('solidbio','elpb_new',t,n);
csi_jexc('elpb_old',t,n) = csi('solidbio','elpb_old',t,n);
csi_jexc('elbigcc',t,n) = csi('solidbio','elbigcc',t,n);
csi_jexc('eloil_new',t,n) = csi('oil','eloil_new',t,n);
csi_jexc('eloil_old',t,n) = csi('oil','eloil_old',t,n);
csi_jexc('elgastr_new',t,n) = csi('gas','elgastr_new',t,n);
csi_jexc('elgastr_old',t,n) = csi('gas','elgastr_old',t,n);
csi_jexc('elgasccs',t,n) = csi('gas','elgasccs',t,n);
csi_jexc(jexc,t,n)$(map_jexc_kyle(jexc,'nuclear')) = csi_jexc_nuke('elnuclear',t);


* elaborating cooling shares from kyle
cool_share_kyle_fuel_2005(n,fwat_kyle,cool_type) = data_kyle_2005(n,fwat_kyle,cool_type);
cool_share_kyle_fuel_2005(n,fwat_kyle,'pond') = 1 - cool_share_kyle_fuel_2005(n,fwat_kyle,'once') - cool_share_kyle_fuel_2005(n,fwat_kyle,'wet') - cool_share_kyle_fuel_2005(n,fwat_kyle,'dry');
cool_share_kyle_fuel_2005(n,fwat_kyle,'sea') = data_kyle_2005(n,fwat_kyle,'once') * sea_share_once_2005(n);
cool_share_kyle_fuel_2005(n,fwat_kyle,'once') = data_kyle_2005(n,fwat_kyle,'once') * (1 - sea_share_once_2005(n));

cool_share_kyle_fuel_future(n,fwat_kyle,cool_type) = data_kyle_future(n,fwat_kyle,cool_type);
cool_share_kyle_fuel_future(n,fwat_kyle,'pond') = 1 - cool_share_kyle_fuel_future(n,fwat_kyle,'once') - cool_share_kyle_fuel_future(n,fwat_kyle,'wet') - cool_share_kyle_fuel_future(n,fwat_kyle,'dry');
cool_share_kyle_fuel_future(n,fwat_kyle,'sea') = data_kyle_future(n,fwat_kyle,'once') * sea_share_once_future(n);
cool_share_kyle_fuel_future(n,fwat_kyle,'once') = data_kyle_future(n,fwat_kyle,'once') * (1 - sea_share_once_future(n));


* mapping between jexc and fwat_kyle
loop((jexc,fwat_kyle)$map_jexc_kyle(jexc,fwat_kyle),
cool_share_kyle_jexc_2005(n,jexc,cool_type) = cool_share_kyle_fuel_2005(n,fwat_kyle,cool_type);
cool_share_kyle_jexc_future(n,jexc,cool_type) = cool_share_kyle_fuel_future(n,fwat_kyle,cool_type);
);

* setting seawater equal to zero for IGCC technologies
cool_share_kyle_jexc_2005(n,'elcigcc','once') = cool_share_kyle_jexc_2005(n,'elcigcc','once') + cool_share_kyle_jexc_2005(n,'elcigcc','sea');
cool_share_kyle_jexc_2005(n,'elbigcc','once') = cool_share_kyle_jexc_2005(n,'elbigcc','once') + cool_share_kyle_jexc_2005(n,'elbigcc','sea');
cool_share_kyle_jexc_2005(n,'elcigcc','sea') = 0;
cool_share_kyle_jexc_2005(n,'elbigcc','sea') = 0;

cool_share_kyle_jexc_future(n,'elcigcc','once') = cool_share_kyle_jexc_future(n,'elcigcc','once') + cool_share_kyle_jexc_future(n,'elcigcc','sea');
cool_share_kyle_jexc_future(n,'elbigcc','once') = cool_share_kyle_jexc_future(n,'elbigcc','once') + cool_share_kyle_jexc_future(n,'elbigcc','sea');
cool_share_kyle_jexc_future(n,'elcigcc','sea') = 0;
cool_share_kyle_jexc_future(n,'elbigcc','sea') = 0;

* mapping old technologies witch kyle's 2005 and new ones with kyle's future
cool_share_kyle_jexc(n,jexc_new,cool_type) = cool_share_kyle_jexc_future(n,jexc_new,cool_type);
cool_share_kyle_jexc(n,jexc_old,cool_type) = cool_share_kyle_jexc_2005(n,jexc_old,cool_type);

** choosing which cooling shares will be used (between frozen/new_old/linearly changing)
$if %water_cool_share%=='kyle_frozen' cool_share(t,n,jexc,cool_type) = cool_share_kyle_jexc_2005(n,jexc,cool_type);
$if %water_cool_share%=='kyle_new_old' cool_share(t,n,jexc,cool_type) = cool_share_kyle_jexc(n,jexc,cool_type);

* withdrawal and consumption per MWh of excess heat (will be converted in m3/TWh net electricity afterwards)
net2waste_gen(jexc,t,n) = (1-csi_jexc(jexc,t,n)-losses(jexc))/csi_jexc(jexc,t,n);
net2waste_coeff(jexc,n) = 1;

$if %water_method% == 'net_elec' net2waste_gen(jexc,t,n) = 1;
$if %water_method% == 'efficiency' net2waste_coeff(jexc,n) = csi_jexc(jexc,tfirst,n)/(1-losses(jexc)-csi_jexc(jexc,tfirst,n));

* USA 2005 efficiency, applied to both new and old technologies
$if %method% == 'efficiency_usa_2005' net2waste_coeff(jexc,n) = csi_jexc_usa_2005(jexc)/(1-losses(jexc)-csi_jexc_usa_2005(jexc));    # for usa and for old technologies, then applied also to the other regions and to new technologies


*electricity production according to cooling shares (just to plot graphs in R)
parameter electricity_cooling(t,n,jexc,cool_type);
parameter capacity_cooling(t,n,jexc,cool_type);

*-------------------------------------------------------------------------------
$elseif %phase%=='after_nashloop'


* withdrawal
water_with_jnet(t,n,jnet,data_type) = with_jnet(jnet, data_type) * MWhtoTWh * Q_EN.l(jnet,t,n) * m3tokm3;
water_with_jexc_fresh(t,n,jexc,data_type) = Q_EN.l(jexc,t,n) * net2waste_gen(jexc,t,n) * (sum((cool_fresh), with_net_jexc(jexc,data_type,cool_fresh) * net2waste_coeff(jexc,n) * MWhtoTWh * cool_share(t,n,jexc,cool_fresh))) * m3tokm3;
water_with_jexc_sea(t,n,jexc,data_type) = Q_EN.l(jexc,t,n) * net2waste_gen(jexc,t,n) * (with_net_jexc(jexc,data_type,'sea') * net2waste_coeff(jexc,n) * MWhtoTWh * cool_share(t,n,jexc,'sea')) * m3tokm3;
water_with_jexc_tot(t,n,jexc,data_type) = water_with_jexc_fresh(t,n,jexc,data_type) + water_with_jexc_sea(t,n,jexc,data_type);

water_with_tot_fresh(t,n,data_type) = sum(jnet, water_with_jnet(t,n,jnet,data_type))+sum(jexc, water_with_jexc_fresh(t,n,jexc,data_type));
water_with_tot(t,n,data_type) = sum(jnet, water_with_jnet(t,n,jnet,data_type)) + sum(jexc, water_with_jexc_fresh(t,n,jexc,data_type)) + sum(jexc, water_with_jexc_sea(t,n,jexc,data_type));

* consumption
water_cons_jnet(t,n,jnet,data_type) = cons_jnet(jnet, data_type) * MWhtoTWh * Q_EN.l(jnet,t,n) * m3tokm3;
water_cons_jexc_fresh(t,n,jexc,data_type) = Q_EN.l(jexc,t,n) * net2waste_gen(jexc,t,n) * sum((cool_fresh), cons_net_jexc(jexc,data_type,cool_fresh) * net2waste_coeff(jexc,n) * MWhtoTWh * cool_share(t,n,jexc,cool_fresh)) * m3tokm3;
water_cons_jexc_sea(t,n,jexc,data_type) = Q_EN.l(jexc,t,n) * net2waste_gen(jexc,t,n) * (cons_net_jexc(jexc,data_type,'sea') * net2waste_coeff(jexc,n) * MWhtoTWh * cool_share(t,n,jexc,'sea')) * m3tokm3;
water_cons_jexc_tot(t,n,jexc,data_type) = water_cons_jexc_fresh(t,n,jexc,data_type) + water_cons_jexc_sea(t,n,jexc,data_type);

water_cons_tot_fresh(t,n,data_type) = sum(jnet, water_cons_jnet(t,n,jnet,data_type))+sum(jexc, water_cons_jexc_fresh(t,n,jexc,data_type));
water_cons_tot(t,n,data_type) = sum(jnet, water_cons_jnet(t,n,jnet,data_type)) + sum(jexc, water_cons_jexc_fresh(t,n,jexc,data_type)) + sum(jexc, water_cons_jexc_sea(t,n,jexc,data_type));

*electricity production according to cooling shares (just to plot graphs in R)
electricity_cooling(t,n,jexc,cool_type) = Q_EN.l(jexc,t,n) * cool_share(t,n,jexc,cool_type);
capacity_cooling(t,n,jexc,cool_type) = K_EN.l(jexc,t,n) * cool_share(t,n,jexc,cool_type);


$elseif %phase%=='gdx_items'

* Sets
jexc
jnet
cool_type
data_type
jexc_ccs

* Scalars
m3tokm3
MWhtoTWh

* Parameters
capacity_cooling
cons_jnet
cool_share
cool_share_kyle_jexc
cool_share_kyle_jexc_2005
cool_share_kyle_jexc_future
cool_share_kyle_fuel_2005
cool_share_kyle_fuel_future
csi_jexc
cons_jnet
cons_net_jexc
electricity_cooling
net2waste_gen
net2waste_coeff
with_jnet
with_net_jexc
water_with_jnet
water_with_jexc_fresh
water_with_jexc_sea
water_with_jexc_tot
water_with_tot_fresh
water_with_tot
water_cons_jnet
water_cons_jexc_fresh
water_cons_jexc_sea
water_cons_jexc_tot
water_cons_tot_fresh
water_cons_tot

$endif
