*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - algo/conv_negishi.gms
* Negishi weights
*-------------------------------------------------------------------------------

$set phase %1

*-------------------------------------------------------------------------------
$ifthen.a %phase%=='init'

set ierr / wgt /;
errtol('wgt') = 1.00;

parameter w_negishi(t,n);
parameter w_negishi_iter(run,siter,t,n);

w_negishi(t,n) = ((Q.l('CC',t,n)/l(t,n))**(eta))/(sum(nn,(Q.l('cc',t,nn)/l(t,nn))**(eta)));
w_negishi_iter(to_run(run),'i1',t,n) = w_negishi(t,n);

*-------------------------------------------------------------------------------
$elseif.a %phase%=='check_convergence'

w_negishi(t,n) = ((Q.l('CC',t,n)/l(t,n))**(eta))/(sum(nn,(Q.l('cc',t,nn)/l(t,nn))**(eta)));
w_negishi_iter(run,siter + 1,t,n) = w_negishi(t,n);

* Relative variation in Negishi weigths
* expressed in terms of [% of last seen value].
allerr(run,siter,'wgt') = 100 * sum((tcheck(t), n)$w_negishi_iter(run,siter+1, t, n), abs(w_negishi_iter(run,siter+1, t, n) - w_negishi_iter(run,siter, t, n)) / w_negishi_iter(run,siter+1, t, n));

*-------------------------------------------------------------------------------
$elseif.a %phase%=='gdx_items'

w_negishi
w_negishi_iter

$endif.a