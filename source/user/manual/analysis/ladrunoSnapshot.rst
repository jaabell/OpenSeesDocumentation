.. _ladrunoSnapshot:

ladrunoSnapshot Command
^^^^^^^^^^^^^^^^^^^^^^^

Keeps in-memory copies of the committed state of the model, so that a script can return to an earlier
equilibrium without a database save/restore: the last converged strength reduction factor after a runaway,
the state after gravity, or a branch point of a load path from which several continuations are run.
Available in the Ladruño build of OpenSees.

.. function:: ladrunoSnapshot save <$name>
.. function:: ladrunoSnapshot restore <$name>
.. function:: ladrunoSnapshot clear <$name>

.. csv-table::
   :header: "Argument", "Type", "Description"
   :widths: 10, 10, 40

   save, |string|, keep a copy of the current committed state under $name
   restore, |string|, make the copy named $name the committed state of the model
   clear, |string|, forget the copy named $name
   $name, |string|, "name of the copy (optional). Without a name the default copy is used, so scripts written for a single copy keep working."

Each command returns the number of objects that took part (see below).

A copy holds:

#. the domain time; ``restore`` sets the current and the committed time to it;
#. the committed displacement, velocity and acceleration of every node;
#. the committed state of the material points of materials that support it: ``ASDPlasticMaterial3D``,
   ``ASDConcrete3D`` and ``LadrunoConcrete3D`` (including the IMPL-EX history and the damage),
   ``LadrunoUniaxialJ2``;
#. the element state of ``LadrunoBrick`` that is not in its material points: the hourglass shadow copies
   whose damage degrades the stabilization stiffness of ``-formulation ssp``, the enhanced parameters of
   ``-formulation eas`` and the accumulated strain of ``-geom hypo``.

``restore`` then updates the elements from the restored nodes and restores the material points again, so that
the trial state (tangent, damage) is that of the commit at which the copy was taken. A run continued from a
restored copy repeats the original continuation bit for bit (same analysis options and load path). The
analysis is re-initialized at the next ``analyze`` (the domain is marked as changed).

Not part of the copy: material and element parameters (e.g. strengths changed with ``updateParameter``), the
state of materials and elements that do not support it (the command warns when no material point took part),
load patterns and constraints. ``restore`` refuses if the nodes of the model changed since ``save``. In a
parallel run each process keeps the copy of its own subdomain.

The returned count is the number of objects that saved or restored their state: one per material point, plus,
for ``LadrunoBrick``, one per material slot of the element (``ssp`` passes the command to all eight), one per
hourglass shadow copy and one for the element itself.

.. admonition:: Example

   Return to a branch point and run a second continuation.

   .. code-block:: tcl

      # ... model and analysis definition, run to the branch point ...
      ladrunoSnapshot save branch
      for {set i 0} {$i < 30} {incr i} { analyze 1 }      ;# continuation A
      ladrunoSnapshot restore branch                     ;# back to the branch point, time included
      # ... change the load path ...
      for {set i 0} {$i < 30} {incr i} { analyze 1 }      ;# continuation B
      ladrunoSnapshot clear branch

Code developed by: José A. Abell (U. de los Andes, Chile)
