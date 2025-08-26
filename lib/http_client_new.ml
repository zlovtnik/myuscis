open Types
open Monad
open Lwt.Syntax

(** String utilities *)
let strip_suffix s ~suffix =
  let len = String.length s in
  let suffix_len = String.length suffix in
  if len >= suffix_len && String.sub s (len - suffix_len) suffix_len = suffix then
    String.sub s 0 (len - suffix_len)
  else s

let strip_prefix s ~prefix =
  let len = String.length s in
  let prefix_len = String.length prefix in
  if len >= prefix_len && String.sub s 0 prefix_len = prefix then
    String.sub s prefix_len (len - prefix_len)
  else s

(** Simple Base64 encoding (basic implementation) *)
let base64_encode s =
  let base64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" in
  let len = String.length s in
  let result = Buffer.create ((len + 2) / 3 * 4) in
  let rec encode_chunk i =
    if i < len then (
      let b1 = Char.code s.[i] in
      let b2 = if i + 1 < len then Char.code s.[i + 1] else 0 in
      let b3 = if i + 2 < len then Char.code s.[i + 2] else 0 in
      let n = (b1 lsl 16) lor (b2 lsl 8) lor b3 in
      Buffer.add_char result base64_chars.[n lsr 18];
      Buffer.add_char result base64_chars.[(n lsr 12) land 63];
      if i + 1 < len then Buffer.add_char result base64_chars.[(n lsr 6) land 63] else Buffer.add_char result '=';
      if i + 2 < len then Buffer.add_char result base64_chars.[n land 63] else Buffer.add_char result '=';
      encode_chunk (i + 3)
    )
  in
  encode_chunk 0;
  Buffer.contents result

(** HTTP Client module *)
module Http = struct
  let default_headers = [
    ("User-Agent", "OCaml-USCIS-Client/1.0");
    ("Accept", "application/json");
    ("Content-Type", "application/json");
  ]

  let method_to_string = function
    | GET -> "GET"
    | POST -> "POST" 
    | PUT -> "PUT"
    | DELETE -> "DELETE"
    | PATCH -> "PATCH"

  let create_uri base_url endpoint =
    let base = strip_suffix base_url ~suffix:"/" in
    let endpoint = strip_prefix endpoint ~prefix:"/" in
    Printf.sprintf "%s/%s" base endpoint

  let add_auth_header headers client_id client_secret =
    let credentials = Printf.sprintf "%s:%s" client_id client_secret in
    let encoded = base64_encode credentials in
    ("Authorization", "Basic " ^ encoded) :: headers

  let execute_request config request =
    let open Result_ext in
    let uri = Uri.of_string (create_uri config.base_url request.endpoint) in
    let headers = 
      request.headers @ default_headers 
      |> fun h -> if String.contains request.endpoint "oauth" then
                   add_auth_header h config.client_id config.client_secret
                 else h
      |> fun h -> Cohttp.Header.of_list h
    in
    let meth = 
      match request.method_ with
      | GET -> `GET
      | POST -> `POST
      | PUT -> `PUT  
      | DELETE -> `DELETE
      | PATCH -> `PATCH
    in
    let body = Option.map (fun b -> Cohttp_lwt.Body.of_string b) request.body in
    
    IO.to_result (
      let* (resp, body) = Cohttp_lwt_unix.Client.call 
        ~headers ?body meth uri in
      let* body_string = Cohttp_lwt.Body.to_string body in
      let status_code = Cohttp.Response.status resp |> Cohttp.Code.code_of_status in
      
      if status_code >= 200 && status_code < 300 then
        try
          let json = Yojson.Safe.from_string body_string in
          match request.decoder json with
          | Ok result -> Lwt.return result
          | Error e -> Lwt.fail_with (show_api_error e)
        with
        | Yojson.Json_error msg -> 
          Lwt.fail_with (show_api_error (ParseError msg))
      else
        let error_msg = Printf.sprintf "HTTP %d: %s" status_code body_string in
        Lwt.fail_with (show_api_error (HttpError (status_code, error_msg)))
    ) >>| function
    | Ok result -> Ok result
    | Error msg -> 
      if String.contains msg "HTTP" then
        Error (HttpError (0, msg))
      else if String.contains msg "Parse" then  
        Error (ParseError msg)
      else
        Error (NetworkError msg)
end
