*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - algo/conv_admm.gms
* ADMM algorithm
* - Enable adaptive penalty with --admm_adaptive_penalty=1
*     if market convergence is slow
*     see ADMM residual balancing parameters below, for more tuning options
*-------------------------------------------------------------------------------

$set phase %1

*$setglobal admm_adaptive_penalty

*-------------------------------------------------------------------------------
$ifthen.a %phase%=='init'

* ADMM residual balancing parameters
** Threshold for ratio between scaled residuals to trigger change in rho
$setglobal admm_mu 5
** Multiplicative factor used to increase or decrease rho
** (use either number or "dynamic")
$setglobal admm_tau 2
** If admm_tau is dynamic, max tau to use
$setglobal admm_tau_max 10
** Order of magnitude between relative primal and dual residuals, oil market
$setglobal admm_csi_exp_oil 0
** Order of magnitude between relative primal and dual residuals, nip market
$setglobal admm_csi_exp_nip 0
** Inertia for price update
$setglobal admm_inertia 0.2

parameters
    u_admmiter(siter,*,t) 'ADMM dual variable scaled'
    x_admmiter(siter,*,t,n) 'Regional trade imbalance over iterations'
    xbar_admmiter(siter,*,t) 'Average trade imbalance over iterations'
    z_admm(*,t,n) 'ADMM copy variable of x used for trade clearing'
    z_admmiter(siter,*,t,n) 'ADMM copy variable of x used for trade clearing over iterations'
    r_admm(siter,*) 'ADMM primal residual'
    rrel_admm(siter,*) 'ADMM relative primal residual'    
    s_admm(siter,*) 'ADMM dual residual'
    srel_admm(siter,*) 'ADMM relative dual residual'    
    delta_price_off(t) 'Offset for proposed ADMM price to fit into WITCH price update framework'
    csi_admm(*) 'ADMM scaling coefficient to balance primal and dual residuals'
    admm_tau(siter,*) 'ADMM multiplicative factor used to increase or decrease rho'
    rho_admmiter(run,siter,*,t) 'rho value of the ADMM algorithm over iteration'
    allerr_admm(run,siter,*,t) 'error values algorithm over iteration by t'
    proximal_weight(*,t) 'weight on the proximal regularization'
    step_price(siter,*,t) 'adaptative multiplier of the step of the algorithm'
;

parameter scale_update_admm(siter,*,t);
scale_update_admm(siter,mkt,t) = 1;

scalar admm_mu 'ADMM threshold for ratio between scaled residuals to trigger change in rho' / %admm_mu% /;

csi_admm('oil') = 1e%admm_csi_exp_oil%;
csi_admm('nip') = 1e%admm_csi_exp_nip%;

proximal_weight(mkt,t) = 1;
step_price(siter,mkt,t) = 1;

*-------------------------------------------------------------------------------
$elseif.a %phase%=='before_solve'

t_admm(mkt,t) = yes$(sum(n$trading_t(mkt,t,n),1) gt 0);

if(ord(siter) eq 1,
    z_admm(mkt,t,n)$(t_admm(mkt,t)) = 0;
    u_admm(mkt,t)$(t_admm(mkt,t) and xiny(mkt,f_mkt)) = cast(FPRICE.l(f_mkt,t),f_mkt,mkt)/rho_admm(mkt,t);
    u_admm(mkt,t)$(t_admm(mkt,t) and xiny(mkt,c_mkt)) = cast(CPRICE.l(c_mkt,t),c_mkt,mkt)/rho_admm(mkt,t);
    x_admm('oil',t,n)$(trading_t('oil',t,n)) = Q_FUEL.l('oil',t,n) + sum(jbunk,BUNK_FUEL.l(jbunk,'oil',t,n)) - Q_OUT.l('oil',t,n);
    x_admm(mkt,t,n)$(trading_t(mkt,t,n) and xiny(mkt,c_mkt)) = cast((Q_EMI.l(e,t,n)),e,mkt);
    xbar_admm(mkt,t)$(t_admm(mkt,t)) = (sum(n$trading_t(mkt,t,n),x_admm(mkt,t,n)))/(sum(n$trading_t(mkt,t,n),1));
);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='check_convergence'

* Calculate relative error for oil market as percentage
allerr_admm(run,siter,'oil',t)$(external('oil') and tcheck(t) and sum(n$trading_t('oil',t,n), 1)) = 
    100 * abs(errtrade('oil',t)) * FPRICE.l('oil',t) / 
    (sum(n$trading_t('oil',t,n), Q.l('CC',t,n)) + 1e-5);

* Calculate relative error for carbon markets as percentage  
allerr_admm(run,siter,c_mkt,t)$(external(c_mkt) and tcheck(t) and sum(n$trading_t(c_mkt,t,n), 1)) = 
    100 * abs(errtrade(c_mkt,t)) * CPRICE.l(c_mkt,t) / 
    (sum(n$trading_t(c_mkt,t,n), Q.l('CC',t,n)) + 1e-5);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='external_markets'

* Follow http://stanford.edu/~boyd/papers/pdf/admm_distr_stats.pdf (pp.58-60)
loop((mkt)$(external(mkt) and (sum((t,n)$trading_t(mkt,t,n),1) gt 0)),

    # Store values from previous iteration k
    x_admmiter(siter,mkt,t,n)$trading_t(mkt,t,n) = x_admm(mkt,t,n);
    z_admmiter(siter,mkt,t,n)$trading_t(mkt,t,n) = z_admm(mkt,t,n);
    xbar_admmiter(siter,mkt,t)$(t_admm(mkt,t)) = xbar_admm(mkt,t);

    # Update primal variables x for iteration k+1
    # Oil market: x = Q_FUEL + BUNK_FUEL - Q_OUT 
    x_admm('oil',t,n)$(trading_t('oil',t,n)) = Q_FUEL.l('oil',t,n) + sum(jbunk,BUNK_FUEL.l(jbunk,'oil',t,n)) - Q_OUT.l('oil',t,n);
    # Carbon market: x = Q_EMI
    x_admm(mkt,t,n)$(trading_t(mkt,t,n) and xiny(mkt,c_mkt)) = cast((Q_EMI.l(e,t,n)),e,mkt);

    # Calculate average x across regions
    xbar_admm(mkt,t)$(t_admm(mkt,t)) = sum(n$trading_t(mkt,t,n), x_admm(mkt,t,n));

    # Update prices
    do_price_eq(run,siter,mkt,t) = yes$(t_admm(mkt,t));
    
    # Handle first iteration price initialization
    if(ord(siter) eq 1,
        delta_price_off(t)$xiny(mkt,f_mkt) = cast(FPRICE.l(f_mkt,t),f_mkt,mkt);
        delta_price_off(t)$xiny(mkt,c_mkt) = cast(CPRICE.l(c_mkt,t),c_mkt,mkt);
    else
        delta_price_off(t) = price_iter(run,siter,mkt,t);
    );

    # Update update scheme
    if(ord(siter) gt 6,
        step_price(siter,'oil',t)$(ord(siter) gt 6) = sum(ssiter$(ord(ssiter) eq ord(siter) - 6), step_price(ssiter,'oil',t)) * 
            max(0.1,
                2 * abs(sum((tt,ssiter)$(ord(ssiter) ge ord(siter) - 6 and ord(ssiter) lt ord(siter) and delta_price(run,ssiter,'oil',tt) ne 0), 
                    abs(delta_price(run,ssiter,'oil',tt)) / delta_price(run,ssiter,'oil',tt))
                / sum((tt,ssiter)$(ord(ssiter) ge ord(siter) - 6 and ord(ssiter) lt ord(siter) and delta_price(run,ssiter,'oil',tt) ne 0), 1))
        );

        proximal_weight('oil',t)$(ord(siter) gt 6) = 1 / max(0.5,
                abs(sum((tt,ssiter)$(ord(ssiter) ge ord(siter) - 6 and ord(ssiter) lt ord(siter) and delta_price(run,ssiter,'oil',tt) ne 0), 
                    abs(delta_price(run,ssiter,'oil',tt)) / delta_price(run,ssiter,'oil',tt))
                / sum((tt,ssiter)$(ord(ssiter) ge ord(siter) - 6 and ord(ssiter) lt ord(siter) and delta_price(run,ssiter,'oil',tt) ne 0), 1))
        );

    else
        step_price(siter,'oil',t) = 1;
        proximal_weight('oil',t) = 1;
    );    

    # Calculate price updates with minimum threshold
    delta_price(run,siter,mkt,t)$(t_admm(mkt,t)) = step_price(siter,mkt,t) * xbar_admm(mkt,t) * rho_admm(mkt,t) / card(nn);

    delta_price(run,siter,mkt,t)$(delta_price(run,siter,mkt,t) ge 0.2 * FPRICE.l('oil',t)) = 0.2 * FPRICE.l('oil',t);
    delta_price(run,siter,mkt,t)$(delta_price(run,siter,mkt,t) le - 0.2 * FPRICE.l('oil',t)) = - 0.2 * FPRICE.l('oil',t);

    # Apply inertia to price updates after second iteration
    loop(siterm1$pre_siter(siterm1,siter),
        delta_price(run,siter,mkt,t)$(ord(siter) gt 1) = (1 - %admm_inertia%) * delta_price(run,siter,mkt,t) + %admm_inertia% * delta_price(run,siterm1,mkt,t);
    );

$ifthen.x set admm_adaptive_penalty
    # Adaptive penalty parameter updates based on residuals
    # See https://arxiv.org/pdf/1704.06209.pdf

    # Update auxiliary variable z 
    z_admm(mkt,t,n)$trading_t(mkt,t,n) = u_admmiter(siter,mkt,t) - u_admm(mkt,t) + x_admm(mkt,t,n);

    # Calculate primal residuals and relative primal residuals
    r_admm(siter,mkt) = sum((t,n)$(trading_t(mkt,t,n) and tcheck(t)), power(u_admm(mkt,t) - u_admmiter(siter,mkt,t), 2));
    rrel_admm(siter,mkt) = div0(
        r_admm(siter,mkt), max(
            sum((t,n)$(trading_t(mkt,t,n) and tcheck(t)), power(x_admm(mkt,t,n), 2)),
            sum((t,n)$(trading_t(mkt,t,n) and tcheck(t)), power(u_admm(mkt,t), 2))
        ));

    # Calculate dual residuals and relative dual residuals
    s_admm(siter,mkt) = sum((t,n)$(trading_t(mkt,t,n) and tcheck(t)), power(rho_admm(mkt,t)*(z_admm(mkt,t,n) - z_admmiter(siter,mkt,t,n)), 2));
    srel_admm(siter,mkt) = div0(
        sum((t,n)$(trading_t(mkt,t,n) and tcheck(t)), power((z_admm(mkt,t,n) - z_admmiter(siter,mkt,t,n)), 2)),
        sum((t,n)$(trading_t(mkt,t,n) and tcheck(t)), power(u_admm(mkt,t), 2))
        );

    # Store current rho value
    rho_admmiter(run,siter,mkt,t) = rho_admm(mkt,t);

    # Calculate adaptive step size tau
    $$ifthen.tdyn %admm_tau%=='dynamic'
        admm_tau(siter,mkt) = sqrt(div0(rrel_admm(siter,mkt), srel_admm(siter,mkt) * csi_admm(mkt)));
        if(admm_tau(siter,mkt) ge 1,
            admm_tau(siter,mkt) = min(admm_tau(siter,mkt), %admm_tau_max%);
        else
            admm_tau(siter,mkt) = 1/max(admm_tau(siter,mkt), 1/%admm_tau_max%);
        );
    $$else.tdyn
        admm_tau(siter,mkt) = %admm_tau%;
    $$endif.tdyn

    # Update penalty parameter rho based on residual balance
    if(rrel_admm(siter,mkt) gt admm_mu * srel_admm(siter,mkt) * csi_admm(mkt),
        rho_admm(mkt,t) = admm_tau(siter,mkt)*rho_admm(mkt,t);
    elseif srel_admm(siter,mkt) * csi_admm(mkt) gt admm_mu * rrel_admm(siter,mkt),
        rho_admm(mkt,t) = 1/admm_tau(siter,mkt)*rho_admm(mkt,t);
    );

    # Rescale dual variables and auxiliary variables
    u_admm(mkt,t)$(t_admm(mkt,t)) = rho_admmiter(run,siter,mkt,t) / rho_admm(mkt,t) * u_admm(mkt,t);
    z_admm(mkt,t,n)$trading_t(mkt,t,n) = rho_admmiter(run,siter,mkt,t) / rho_admm(mkt,t) * u_admmiter(siter,mkt,t) -
        u_admm(mkt,t) + x_admm(mkt,t,n);

$endif.x

);

$endif.a