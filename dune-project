(lang dune 3.0)

(package
 (name myuscis)
 (depends 
  ocaml
  dune
  lwt
  cohttp-lwt-unix
  yojson
  ppx_deriving
  ppx_deriving_yojson
  uri))
