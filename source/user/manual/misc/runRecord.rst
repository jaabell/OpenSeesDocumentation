.. _runRecord:

Run record (cluster run database)
*********************************

OpenSees can write a short JSON summary of each run for a cluster run database: version, model size, analysis
options, steps, iterations, convergence failures, time per phase, output written and peak memory. There is no
command. The record is controlled by two environment variables and is **off unless both are set** when the
program starts:

.. list-table::
   :header-rows: 1

   * - Variable
     - Meaning
   * - ``ESMERALDA_RUNLOG_DIR``
     - Directory the record is written to (a spool directory set by the cluster).
   * - ``SLURM_JOB_ID``
     - Set by Slurm inside a job. Without it nothing is written.

When it is off, the program behaves exactly as without the feature. When it is on:

* At exit, rank 0 writes one file ``<SLURM_JOB_ID>.<SLURM_STEP_ID or 0>.opensees.<pid>.json``, mode ``0600``,
  written atomically (a ``.tmp`` file renamed into place).
* During long analyses a partial record (``"final": false``) is rewritten every 600 s, so a job that is
  cancelled or runs out of time still leaves a record. The final record replaces it.
* If the file cannot be written, one warning line is printed to stderr and the analysis is not affected.
* The record holds no environment variables other than the Slurm job, step, node list and task counts, no
  credentials, and no paths outside the working directory (a script outside it is recorded by file name only).

Works with OpenSees (Tcl), OpenSeesPy, OpenSeesMP and OpenSeesSP. OpenSeesMP reduces the timings (maximum over the
ranks), the output sizes and the memory over all ranks. OpenSeesSP records rank 0 only.

What is recorded
================

``schema``, ``app``, ``app_version``, ``git_commit``, ``build``, ``interpreter``
   Format version (``esmeralda-run/1``) and the build of OpenSees.

``slurm``
   ``job_id``, ``step_id``, ``nodes`` (the expanded node list), ``ntasks``, ``cpus_per_task``, ``mpi_ranks``.

``start_utc``, ``end_utc``, ``wall_s``, ``exit``, ``final``
   ``exit`` is ``ok`` or ``error``. A Tcl script that stops with an error is recorded as ``error`` even though the
   interpreter exits with status 0. OpenSeesPy does not record ``exit``, because the Python exit status is not
   known when the record is written.

``input``
   The script and its SHA-256.

``model``
   ``ndm``, ``ndf``, ``n_nodes``, ``n_elements``, ``n_equations`` and counts of element and material classes, of
   the largest model analyzed.

``options``
   Analysis options as given to the ``system``, ``numberer``, ``constraints``, ``test`` (with ``test_tol``),
   ``algorithm``, ``integrator`` and ``analysis`` commands.

``analysis``
   One entry per *segment*: consecutive ``analyze`` calls with the same options and analysis type. A script that
   calls ``analyze 1`` in a loop gives one entry. Each entry has ``analyze_calls``, ``steps`` (converged steps,
   including sub-steps), ``iterations_total``, ``iterations_max``, ``convergence_failures`` (failed solution
   attempts), ``failed_calls`` (``analyze`` calls that returned an error), ``dt_min``, ``dt_max``, ``n_equations``,
   ``wall_s``, ``phases_s`` and ``options``. The phases are ``solve`` (linear solver), ``io`` (recorders) and
   ``assemble`` (everything else in the step: element state determination, assembly, commit).

``io``
   ``bytes_written`` (size at exit of the files opened by recorders), ``files_written`` and ``recorders``.

``peak_rss_kb``
   Peak resident memory of the process (maximum over the ranks in OpenSeesMP).

Example: a static analysis of 162 ten-node tetrahedra (fields shortened, one options block left out):

.. code-block:: json

   {
     "schema": "esmeralda-run/1", "app": "opensees", "app_version": "3.8.0 b37b84354",
     "build": "gcc 16.2.1 20260810; OpenSees", "interpreter": "tcl",
     "slurm": {"job_id": 502, "step_id": 0, "mpi_ranks": 1},
     "start_utc": "2026-12-03T02:20:59Z", "end_utc": "2026-12-03T02:21:24Z",
     "wall_s": 25.45, "exit": "ok", "final": true,
     "input": {"script": "C0.tcl", "script_sha256": "f9427cc2..."},
     "model": {"ndm": 3, "ndf": 3, "n_nodes": 343, "n_elements": 162, "n_equations": 1023,
               "element_types": {"TenNodeTetrahedron": 162},
               "material_types": {"ASDConcrete3DMaterial": 1, "TimeVaryingMaterial": 1}},
     "options": {"system": "BandGeneral", "numberer": "RCM", "constraints": "Transformation",
                 "test": "EnergyIncr", "algorithm": "NewtonLineSearch", "integrator": "LoadControl",
                 "analysis": "Static", "test_tol": 0.001},
     "analysis": [
       {"name": "Static #1", "kind": "Static", "analyze_calls": 96, "steps": 96,
        "iterations_total": 194, "iterations_max": 4, "convergence_failures": 0, "failed_calls": 0,
        "dt_min": 0, "dt_max": 0.0208333333, "n_equations": 1023, "wall_s": 24.00,
        "phases_s": {"assemble": 5.74, "solve": 18.26, "io": 0.0000054}}
     ],
     "io": {"bytes_written": 0, "files_written": 0, "recorders": 0, "io_s_outside_analysis": 0},
     "peak_rss_kb": 67280,
     "mpi_reduced": false
   }

To try it outside a cluster:

.. code-block:: bash

   mkdir -p /tmp/spool
   ESMERALDA_RUNLOG_DIR=/tmp/spool SLURM_JOB_ID=1 OpenSees model.tcl
   cat /tmp/spool/1.0.opensees.*.json

Code developed by: José A. Abell (U. de los Andes, Chile)
