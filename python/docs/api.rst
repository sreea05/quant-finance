API Reference
=============

.. module:: quant_finance

.. data:: __version__
   :type: str

   The package version, e.g. ``"0.1.0"`` (the same as the C++ ``qf::version``).

Functions
---------

.. autofunction:: quant_finance.example.scale_matrix

Logging
-------

.. automodule:: quant_finance.logger
   :no-members:

.. autoclass:: quant_finance.logger.Level
   :members:
   :undoc-members:

.. autoclass:: quant_finance.logger.Logger
   :members: get, set_level, get_level, forward_to_python_logging, trace, debug, info,
      warn, error, critical, flush

.. autodata:: quant_finance.logger.PYTHON_LOGGER_NAME

.. autodata:: quant_finance.logger.TRACE
