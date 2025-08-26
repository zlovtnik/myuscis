open Types

(** Simple string contains function *)
let contains_substring s sub =
  let len_s = String.length s in
  let len_sub = String.length sub in
  let rec search i =
    if i + len_sub > len_s then false
    else if String.sub s i len_sub = sub then true
    else search (i + 1)
  in
  if len_sub = 0 then true else search 0

(** Simple Base64 encoding *)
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

(** USCIS API Client *)
module Client = struct
  let default_config = {
    base_url = "https://api-int.uscis.gov";
    client_id = "";
    client_secret = "";
    timeout = 30.0;
  }

  let create_config ~client_id ~client_secret ?(base_url="https://api-int.uscis.gov") ?(timeout=30.0) () =
    { base_url; client_id; client_secret; timeout }

  let create_uri base_url endpoint =
    let base = if String.ends_with ~suffix:"/" base_url then 
                 String.sub base_url 0 (String.length base_url - 1) 
               else base_url in
    let endpoint = if String.starts_with ~prefix:"/" endpoint then
                    String.sub endpoint 1 (String.length endpoint - 1)
                   else endpoint in
    Printf.sprintf "%s/%s" base endpoint

  let add_auth_header headers client_id client_secret =
    let credentials = Printf.sprintf "%s:%s" client_id client_secret in
    let encoded = base64_encode credentials in
    ("Authorization", "Basic " ^ encoded) :: headers

  (** OAuth Token Request *)
  let token_decoder json =
    try
      let access_token = Yojson.Safe.Util.member "access_token" json |> Yojson.Safe.Util.to_string in
      let token_type = Yojson.Safe.Util.member "token_type" json |> Yojson.Safe.Util.to_string in
      let expires_in = 
        try Some (Yojson.Safe.Util.member "expires_in" json |> Yojson.Safe.Util.to_int)
        with _ -> None
      in
      let scope = 
        try Some (Yojson.Safe.Util.member "scope" json |> Yojson.Safe.Util.to_string)
        with _ -> None
      in
      Ok { access_token; token_type; expires_in; scope }
    with
    | Yojson.Safe.Util.Type_error (msg, _) -> Error (ParseError msg)
    | exn -> Error (ParseError (Printexc.to_string exn))

  let execute_request config request =
    let uri = Uri.of_string (create_uri config.base_url request.endpoint) in
    let headers = 
      if contains_substring request.endpoint "oauth" then
        add_auth_header request.headers config.client_id config.client_secret
      else
        request.headers
    in
    let headers = ("User-Agent", "OCaml-USCIS-Client/1.0") :: 
                  ("Accept", "application/json") :: headers in
    let cohttp_headers = Cohttp.Header.of_list headers in
    let meth = 
      match request.method_ with
      | GET -> `GET
      | POST -> `POST
      | PUT -> `PUT  
      | DELETE -> `DELETE
      | PATCH -> `PATCH
    in
    let body = Option.map (fun b -> Cohttp_lwt.Body.of_string b) request.body in
    
    Lwt.catch
      (fun () ->
        Lwt.bind (Cohttp_lwt_unix.Client.call ~headers:cohttp_headers ?body meth uri) 
        (fun (resp, body) ->
          Lwt.bind (Cohttp_lwt.Body.to_string body) 
          (fun body_string ->
            let status_code = Cohttp.Response.status resp |> Cohttp.Code.code_of_status in
            
            if status_code >= 200 && status_code < 300 then
              try
                let json = Yojson.Safe.from_string body_string in
                match request.decoder json with
                | Ok result -> Lwt.return (Ok result)
                | Error e -> Lwt.return (Error e)
              with
              | Yojson.Json_error msg -> 
                Lwt.return (Error (ParseError msg))
            else
              let error_msg = Printf.sprintf "HTTP %d: %s" status_code body_string in
              Lwt.return (Error (HttpError (status_code, error_msg)))
          )))
      (fun exn -> 
        Lwt.return (Error (NetworkError (Printexc.to_string exn))))

  let get_access_token config =
    let request = {
      method_ = POST;
      endpoint = "/oauth/accesstoken";
      headers = [("Content-Type", "application/x-www-form-urlencoded")];
      body = Some "grant_type=client_credentials";
      decoder = token_decoder;
    } in
    execute_request config request

  (* Simple request builders *)
  let build_request ?(headers=[]) ?(body=None) method_ endpoint decoder =
    { method_; endpoint; headers; body; decoder }

  let get endpoint decoder = build_request GET endpoint decoder
  let post endpoint decoder = build_request POST endpoint decoder
  let put endpoint decoder = build_request PUT endpoint decoder
  let delete endpoint decoder = build_request DELETE endpoint decoder
end
