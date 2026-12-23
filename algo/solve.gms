*-------------------------------------------------------------------------------
* WITCH 6.0-ScenarioMIP - algo/solve.gms
* Interface with CONOPT Solver Configuration
* This section handles solver setup, version-specific settings,
* and optimization parameters
*-------------------------------------------------------------------------------

$ifthen.si %1=="init"

* Determine if gams links the solver using temporary files (Grid computing environment) or the memory (Threads)
* More details at https://www.gams.com/latest/docs/UG_GamsCall.html#GAMSAOsolvelink
$if not set solvergrid $setglobal solvergrid 'file'
$if %parallel%=='incore' $setglobal solvergrid 'memory'
$ifthen.x %solvergrid%=='memory'
$setglobal solvelink %solvelink.AsyncThreads%
$if %parallel%=='false' $setglobal solvelink %solveLink.loadLibrary%
$else.x
$setglobal solvelink %solvelink.AsyncGrid%
$if %parallel%=='false' $setglobal solvelink %solveLink.chainScript% 
$endif.x

* Solver tuning
* Use CONOPT 3 by default.
* GAMS40+: CONOPT 3 becomes slow. CONOPT 4 is faster but can get stuck.
* GAMS46+: Solver alias conopt now equals conopt4.

if(%system.GamsVersion% >= 410,
put_utility 'log' / '> WARNING: CONOPT3 might be slow! Use rather GAMS<=40';
);

file opt / '%gams.curdir%conopt.opt' /;

file opt / '%gams.curdir%conopt.opt' /;
put opt;

* CONOPT 3
if(%system.GamsVersion% < 460,
put 'rtredg=1e-12'/;
put 'rtbndt=1e-12'/;
);

* CONOPT 4
if(%system.GamsVersion% >= 460,
put 'Tol_Optimality=1e-12'/;
put 'Tol_Bound=1e-10'/;
);

putclose opt;

file opt3 / '%gams.curdir%conopt3.opt' /;
put opt3;
put 'rtredg=1e-12'/;
put 'rtbndt=1e-12'/;
putclose opt3;


*-------------------------------------------------------------------------------
* Initialization
*-------------------------------------------------------------------------------
* Maximum number of retries when encountering infeasibilities
set retry 'Solve retries after infeasibilities' / 1*10 /;

* Solution report metrics tracked for each solve
set irep 'Solution report entries' /
    status      'Solver termination status'
    objval      'Objective function value'
    solvestat   'Solver status'
    modelstat   'Model status' 
    iterusd     'Iterations used'
    resusd      'Resources used'
    numvar      'Number of variables'
    numequ      'Number of equations'
    numnz       'Number of nonzeros'
    numvarproj  'Number of variables projected'
    numinfes    'Number of infeasibilities'
    numnopt     'Number of nonoptimal solutions'
    domusd      'Domain violations'
/;

* Solution reporting parameters
parameter solrep(clt,irep)    'Solution report data for each coalition';
parameter remh(clt)           'Remaining solve handles for each coalition';

* Tracking solution status across iterations
set all_optimal(run,siter)    'True if all coalitions reached optimality';
all_optimal(run,siter) = no;
set all_feasible(run,siter)   'True if all coalitions reached feasibility';
all_feasible(run,siter) = no;

* Counters for infeasibilities and non-optimal solutions
parameters 
    nb_clt_infes(run,siter)  'Number of infeasible coalitions'
    nb_clt_noopt(run,siter)  'Number of non-optimal coalitions'
    nb_tot_infes(run,siter)  'Total number of infeasibilities';

* Sets to track problematic coalitions
set cproblem(clt)            'Coalitions with solve issues';
set cproblem2(clt)           'Secondary tracking of problematic coalitions';

* Return code for job status
scalar rcjob                  'Return code for job status';

* Variables to store previous iteration values
variables 
    LAST_I                  'Previous iteration investment'
    LAST_I_EN               'Previous iteration energy investment'
    LAST_I_RD               'Previous iteration R&D investment'
    LAST_I_OUT              'Previous iteration output investment'
    LAST_COST_FUEL          'Previous iteration fuel costs'
;

$else.si

*-------------------------------------------------------------------------------
* Save previous iteration values for convergence checking
*-------------------------------------------------------------------------------

* Store investment values
LAST_I.l('fg',t,n)           = I.l('fg',t,n);        # Final good investment
LAST_I_EN.l(jinv,t,n)        = I_EN.l(jinv,t,n);     # Energy sector investment
LAST_I_RD.l(rd,t,n)          = I_RD.l(rd,t,n);       # R&D investment
LAST_I_OUT.l(extract(f),t,n) = I_OUT.l(f,t,n);       # Resource extraction investment

* Store fuel costs
LAST_COST_FUEL.l(f,t,n)      = COST_FUEL.l(f,t,n);   # Fuel costs

*-------------------------------------------------------------------------------
* Solver macro
*-------------------------------------------------------------------------------
$if set no_speculation $setglobal pb_type dnlp

$macro launchsolve(clt) \
solve witch_&clt maximizing %pb_obj% using %pb_type%; \
if((witch_&clt.solvelink eq %solvelink.AsyncThreads%) or (witch_&clt.solvelink eq %solvelink.AsyncGrid%), \
  remh('&clt') = witch_&clt.handle; \
else savereport(&clt); \
  checkforproblems('&clt'));

*-------------------------------------------------------------------------------
* Initialization solver parameters
*-------------------------------------------------------------------------------
* Set solver options
option nlp            = conopt;      # Use CONOPT for NLP problems
if(%system.GamsVersion% >= 460,
option nlp            = conopt3;     # Use CONOPT for NLP problems
);
option dnlp           = conopt;      # Use CONOPT for DNLP problems  
option cns            = conopt;      # Use CONOPT for CNS problems
option iterlim        = %max_soliter%; # Maximum iterations
option reslim         = %max_soltime%; # Maximum solution time
option decimals       = 8;           # Output precision
option holdFixedAsync = 1;           # Keep fixed variables during async solves

* Control solver output
option sysout         = off;          # Suppress solver output in LST file
option limcol         = %limcol%;     # Limit columns in output
option limrow         = %limrow%;     # Limit rows in output
$if not set verbose option sysout   = off;
$if not set verbose option solprint = off;

* Initialize solution tracking
timer                 = timeelapsed;  # Start timing
solrep(clt,irep)      = na;           # Clear solution report
remh(clt)             = 0;            # Clear remaining handles
cproblem(clt)         = no;           # Clear problem tracking

*-------------------------------------------------------------------------------
* Check if everything is OK
*-------------------------------------------------------------------------------

abort$(execerror gt 0) 'Please check execution errors!';

*-------------------------------------------------------------------------------
* Create debug gdx with debugging flags
*-------------------------------------------------------------------------------

$ifthen.x set debug_before_solve 
debug
abort$1 'stop!'; 
$endif.x 

$ifthen.x set debug_all_iter 
debug_run_iter
$endif.x 

*-------------------------------------------------------------------------------
* Launch a solver for each coalition
*-------------------------------------------------------------------------------
put_utility 'log' / 'Submitting problems to solver...';

$label start_loop
$if "a%1"=="a" $goto end_loop
launchsolve(%1)
$shift
$goto start_loop
$label end_loop

*-------------------------------------------------------------------------------
* Retrieve solution in parallel model
*-------------------------------------------------------------------------------
put_utility 'log' / 'Retrieving solutions from solver...';

repeat

    put_utility 'log' / 'Waiting for solutions to complete...';
    put_utility 'log' / 'Remaining handles: ' card(remh):0.0;

    loop(clt$remh(clt),
      if(handleStatus(remh(clt)) = 1,
        put_utility 'log' / 'Solving coalition: ' clt.tl:0;
      );
    );

    # Check for ready solutions to collect
    display$readyCollect(remh, 60) 'Problem waiting for next instance to complete';
        
    # Process any completed solutions
    loop(clt$handlecollect(remh(clt)),

        put_utility 'log' / 'Collecting solution for coalition: ' clt.tl:0;

        # Get solution status
        solrep(clt,'status') = handlestatus(remh(clt));
        
        # Save solution report
        forsameclt(savereport,clt);
        
        # Clean up handle
        abort$handledelete(remh(clt)) 'Error deleting solution handle';
        remh(clt) = 0;
        
        # Check solution for problems
        checkforproblems(clt);
    );
until(card(remh) eq 0); # Continue until all solutions collected

*-------------------------------------------------------------------------------
* Rerun individual problem in case of infeasibility in parallel
*-------------------------------------------------------------------------------
put_utility 'log' / 'Rerunning individual problem in case of infeasibility in parallel...';

* rerun can be increased to get more optimal solutions but it will take longer
* In some cases, a higher rerun can help to get a convergence, not in bau.
$if not set rerun $setglobal rerun 2

$macro seqsolve(clt) \
  witch_&clt.solvelink = %solveLink.chainScript%; \
  launchsolve(&clt); \
  witch_&clt.solvelink = %solvelink%;

* Rerun models that had errors up to %rerun% times
loop(retry$((card(cproblem) gt 0) and (ord(retry) le %rerun%) ),
    
    # Track which coalitions need to be rerun
    cproblem2(clt) = yes$cproblem(clt);
    
    # Launch solves for problematic coalitions
    loop(cproblem2(clt),
        forsameclt(launchsolve,clt);
    );

    # Wait for and process solutions
    repeat
        # Check for ready solutions
        rcjob = readyCollect(remh);
        display$rcjob rcjob;
        abort$(rcjob>1) 'Problem waiting for model';

        # Process any completed solutions
        loop(clt$(cproblem2(clt) and handlecollect(remh(clt))),
            # Get solution status
            solrep(clt,'status') = handlestatus(remh(clt));
            
            # Save solution report
            forsameclt(savereport,clt);
            
            # Clean up handle
            abort$handledelete(remh(clt)) 'ERROR: problem deleting handles';
            remh(clt) = 0;
            
            # Check if solution resolved problems
            checkforproblems(clt);
        );
    until(card(remh) eq 0);
);

* Rerun problematic models sequentially to get detailed solution reports
* This is needed since parallel runs don't provide full solution details
$ifthen.x set verbose
put_utility 'log' / 'Rerunning problematic models sequentially for detailed reporting...';

* Only proceed if there are problems to resolve
if(card(cproblem) gt 0,
  # Solve each problematic coalition sequentially
  loop(cproblem2(clt),
      forsameclt(seqsolve,clt);
  );
);

$endif.x

* Store model status for the current run and iteration
* Track various solution metrics across all coalitions:
* - Whether all solutions are optimal (modelstat 1 or 2)
* - Whether all solutions are at least feasible (modelstat 2 or 7) 
* - Count of infeasible coalitions (modelstat 4, 5 or 6)
* - Count of non-optimal but feasible coalitions (modelstat 7)
* - Total number of infeasibilities across all coalitions

* All coalitions optimal if sum of modelstats <= 2 * number of coalitions
* (since optimal=1, locally optimal=2)
all_optimal(run,siter) = yes$(sum(clt, solrep(clt,'modelstat')) le card(clt)*2);

* All coalitions feasible if every coalition has modelstat of 2 or 7
all_feasible(run,siter) = yes$(sum(clt$((solrep(clt,'modelstat') eq %modelStat.locally Optimal%) 
                              or (solrep(clt,'modelstat') eq %modelStat.feasibleSolution%)), 1) 
                              eq card(clt));

* Count coalitions with any type of infeasibility
nb_clt_infes(run,siter) = sum(clt$(solrep(clt,'modelstat') eq %modelStat.infeasible%
                           or solrep(clt,'modelstat') eq %modelStat.locallyInfeasible%
                           or solrep(clt,'modelstat') eq %modelStat.intermediateInfeasible%), 1);

* Count coalitions that found feasible but non-optimal solutions
nb_clt_noopt(run,siter) = sum(clt$(solrep(clt,'modelstat') eq %modelStat.feasibleSolution%), 1);

* Sum total infeasibilities across all coalitions
nb_tot_infes(run,siter) = sum(clt, solrep(clt,'numinfes'));

$endif.si
