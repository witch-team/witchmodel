*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - modules/mod_socecon.gms
* Socioeconomic module on demography, inequality, institutions etc.
*-------------------------------------------------------------------------------

$ifthen  %phase%=='sets'

set educat 'Category of educational attainment level' /
    'Under 15'
    'No education'
    'Primary Education'
    'Secondary Education'
    'Tertiary Education'
    'Total'
/;

set var /
    'population'
    'education'
/;

set agecat /
    'below15'
    'labour_force'
    'over70'
/;

*-------------------------------------------------------------------------------
$elseif %phase%=='include_data'

* validation and calibration data
Parameter socecon_valid_wdi_mean(*,t,n), socecon_valid_wdi_sum(*,t,n), socecon_valid_weo_mean(*,t,n), socecon_valid_weo_sum(*,t,n), socecon_valid_inequality(*,t,n);
$gdxin '%datapath%data_validation'
$loaddc socecon_valid_wdi_mean, socecon_valid_wdi_sum, socecon_valid_weo_mean, socecon_valid_weo_sum, socecon_valid_inequality
$gdxin

*Load Education and Urbanisation Data from SSP database
Parameter education_population(t,n,var,agecat,educat) 'Mio. people per education class';
load_from_ssp(education_population,'t,n,var,agecat,educat',%baseline%,mod_socecon)

Parameter education_years(t,n) 'Years of Schooling';
#compute years_schooling based on http://www.uis.unesco.org/Education/Documents/mean-years-schooling-indicator-methodology-en.pdf
#only >=25 years
#c("No Education", "Primary Education", "Secondary Education", "Tertiary Education", "Total", "Under 15"), => c(0,4,12,16, NA, NA)
Parameter eduyears(educat)/
'No Education'          0
'Primary Education'     4 
'Secondary Education'  12
'Tertiary Education'   16
/;
education_years(t,n) = sum((educat,agecat)$(not sameas(agecat,'below15')), education_population(t,n,'education',agecat,educat) * eduyears(educat)) / sum((educat,agecat)$(not sameas(agecat,'below15')), education_population(t,n,'education',agecat,educat)); 

Parameter urbanisation(t,n) 'Urbanisation rate';
load_from_ssp(urbanisation,'t,n',%baseline%,mod_socecon)
urbanisation(t,n)$(year(t) gt 2100) = valuein(2100, urbanisation(tt,n));
*2005 data from WDI (SSP data starts only from 2010!):
urbanisation(tfirst,n) = socecon_valid_wdi_mean('urbanisation',tfirst,n);

* Governance
Parameter governance(t,n) 'Governance index';
load_from_ssp(governance,'t,n',%baseline%,mod_socecon)
governance(t,n)$(year(t) gt 2100) = valuein(2100, governance(tt,n));


Parameter life_satisfaction(t,n) 'Life satisfaction and happiness indicators and variables';
Parameter life_satisfaction_valid_whr(t,n);
$gdxin '%datapath%data_validation'
$loaddc life_satisfaction_valid_whr
$gdxin
life_satisfaction(t,n) = life_satisfaction_valid_whr(t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='after_solve'

*For now only report happinesss / life satisfaction, based on regressions from the WOrld Happiness Reports 2015-2017
*based on semi elasticity of 0.34 from Table 2.1 in http://worldhappiness.report/wp-content/uploads/sites/2/2016/03/HR-V1Ch2_web.pdf
life_satisfaction(t,n)$(year(t) gt 2015) = valuein(2015, life_satisfaction(tt,n)) + 0.34 * (log(Q.l('y',t,n)*mer2ppp(t,n)/l(t,n))-log(valuein(2015, Q.l('y',tt,n)*mer2ppp(t,n)/l(tt,n))));

*-------------------------------------------------------------------------------
$elseif %phase%=='summary_report'

*Create additional variable to take model variables to match validation data
Variable SOCECON(*,t,n);
SOCECON.l('gcf_total',t,n) = sum(g, I.l(g,t,n)) + sum(rd, I_RD.l(rd,t,n)) * rd_crowd_out + sum(jinv, I_EN.l(jinv,t,n)) + I_EN_GRID.l(t,n) + sum(extract(f), I_OUT.l(f,t,n));
SOCECON.l('gdp',t,n) = Q.l('y',t,n);
SOCECON.l('gdp-ppp',t,n) = Q.l('y',t,n) * mer2ppp(t,n);
SOCECON.l('population',t,n) = l(t,n);

*-------------------------------------------------------------------------------
$elseif %phase%=='gdx_items'

* Parameters
education_population
education_years
urbanisation
socecon_valid_wdi_mean
socecon_valid_wdi_sum
socecon_valid_weo_mean
socecon_valid_weo_sum
socecon_valid_inequality
life_satisfaction
governance
SOCECON

$endif

