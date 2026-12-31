ExUnit.start()

# Send every request to Req.Test instead of the network.
Req.default_options(plug: {Req.Test, PDFShift.Client})

# Configure environment for tests
Application.put_env(:pdf_shift, :client_module, PDFShift.MockClient)
Application.put_env(:pdf_shift, :test_mode, true)
