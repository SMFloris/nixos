{ lib, fetchPypi, python3Packages }:

python3Packages.buildPythonApplication rec {
  pname = "sqlit";
  version = "1.2.11";

  format = "wheel";
  src = fetchPypi {
    pname = "sqlit_tui";
    inherit version format;
    dist = "py3";
    python = "py3";
    hash = "sha256-0KDoeqIPHslst+MjVDQZl1YO+d3t1nc6y9p+3rFO4V0=";
  };

  dependencies = with python3Packages; [
    docker
    keyring
    pyperclip
    sqlparse
    textual
    textual-fastdatatable
    psycopg2-binary
    pymysql
    requests
  ];

  pythonImportsCheck = [ "sqlit" ];

  meta = with lib; {
    description = "A terminal UI for SQL databases";
    homepage = "https://github.com/Maxteabag/sqlit";
    license = licenses.mit;
    mainProgram = "sqlit";
  };
}
