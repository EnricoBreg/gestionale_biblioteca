require "test_helper"

class LoansControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "senza login si viene rimandati al login" do
    sign_out
    get loans_url
    assert_redirected_to new_session_url
  end

  test "richiesta pagina index ritorna successo" do
    get loans_url
    assert_response :success
  end

  test "richiesta pagina new ritorna successo" do
    get new_loan_url
    assert_response :success
  end

  test "ricerca senza risultati" do
    get loans_url, params: { member_id: members(:one).id } # members(:one) non ha prestiti attivi
    assert_select "table", 0
    assert_select "p", "Nessun prestito trovato."
  end

  test "ricerca con risultati" do
    get loans_url, params: { member_id: members(:two).id }
    assert_select "table", 1
    assert_select "tbody tr", 2
  end

  test "azzera togli i filtri e svuota i campi" do
    get loans_url, params: { member_id: members(:two).id }
    assert_select "tbody tr", 2

    assert_select "a[href=?]", loans_path, text: "Azzera"

    link = css_select("a").find { |a| a.text == "Azzera" }["href"]
    get link

    assert_select "tbody tr", 4 # default: vengono mostrati solo prestiti aperti
    assert_select "select[name=member_id] option[selected]", 0
  end

  test "l'elenco mostra solo i prestiti aperti" do
    get loans_url
    assert_select "tbody tr", text: /4PPRMHHB/
    assert_select "tbody tr", text: /INV-0003/
    assert_select "tbody tr", text: /XPXABUWQ/, count: 0 # copia associata a prestito chiuso
  end

  test "prima vengono mostrati i prestiti con scadenza più vicina" do
    get loans_url
    assert_select "tbody tr:first-child", text: /INV-0003/
    assert_select "tbody tr:first-child .badge", text: "Scaduto"
  end

  test "filtro per lettore: righe filtrate e scelta inviata" do
    member = members(:harry)
    get loans_url, params: { member_id: member.id }
    assert_select "tbody tr", text: /INV-0004/ # prestito di Harry
    assert_select "tbody tr", text: /4PPRMHHB/, count: 0 # prestito di Sarah
    assert_select "select[name=member_id] option[selected][value=?]", member.id.to_s
  end

  test "filtro per libro: righe filtrate e scelta inviata" do
    book = books(:two)
    get loans_url, params: { book_id: book.id }
    assert_select "tbody tr", text: /4PPRMHHB/
    assert_select "tbody tr", text: /INV-0003/, count: 0
    assert_select "select[name=book_id] option[selected][value=?]", book.id.to_s
  end

  test "filtro per lettore e per libro: righe filtrate e scelta inviata" do
    book = books(:two)
    member = members(:two)

    get loans_url, params: { book_id: book.id, member_id: member.id }
    assert_select "tbody tr", text: /4PPRMHHB/
    assert_select "tbody tr", text: /INV-0003/, count: 0

    assert_select "select[name=book_id] option[selected][value=?]", book.id.to_s
    assert_select "select[name=member_id] option[selected][value=?]", member.id.to_s
  end

  test "il form propone solo copie disponibili e lettori attivi, con date predefinite" do
    get new_loan_url
    book_copies = "select[name='loan[book_copy_id]'] option"
    assert_select book_copies, text: /XPXABUWQ/           # disponibile perché ritornata
    assert_select book_copies, text: /INV-0001/           # copia mai prestata
    assert_select book_copies, text: /INV-0004/, count: 0 # copia in prestito => non deve comparire

    assert_select "select[name='loan[member_id]'] option", text: /#{members(:inactive).last_name}/, count: 0 # vengono mostrati solo membri attivi
    assert_select "input[name='loan[due_on]'][value=?]", (Date.current + Loan::LOAN_PERIOD).iso8601
  end

  test "la copia passata tramite url viene preselezionata" do
    book_copy = book_copies(:no_lent)
    get new_loan_url, params: { book_copy_id: book_copy.id }
    assert_select "select[name='loan[book_copy_id]'] option[selected][value=?]", book_copy.id.to_s
  end

  test "registra un prestito valido" do
    assert_difference("Loan.count") { post loans_url, params: valid_params }
    assert_redirected_to loans_url
    assert_not_includes BookCopy.available, book_copies(:no_lent)
  end

  test "rifiuta una copia già prestata" do
    assert_no_difference("Loan.count") do
      post loans_url, params: valid_params(book_copy_id: book_copies(:two).id)
    end
    assert_response :unprocessable_content
    assert_select "small.error", /già in prestito/
  end

  test "rifiuta un lettore disattivato anche se inviato a mano" do
    assert_no_difference("Loan.count") do
      post loans_url, params: valid_params(member_id: members(:inactive).id)
    end
    assert_response :unprocessable_content
    assert_select "small.error", /non è attivo/
  end

  test "una scadenza prima dell'inizio viene rifiutata" do
    assert_no_difference("Loan.count") do
      post loans_url, params: valid_params(due_on: Date.current - 1)
    end
    assert_response :unprocessable_content
    assert_select "small.error", /non può precedere/
  end

  test "restituisce: data di oggi e copia torna disponibile" do
    loan = loans(:two) # prestito aperto
    patch close_loan_url(loan)
    assert_redirected_to loans_url # senza Referer
    assert_equal Date.current, loan.reload.returned_on
    assert_includes BookCopy.available, loan.book_copy
  end

  test "torna alla pagina di partenza" do
    loan = loans(:two)
    patch close_loan_url(loan), headers: { "HTTP_REFERER" => member_url(loan.member) }
    assert_redirected_to member_url(loan.member)
  end

  test "un prestito già chiuso non cambia" do
    loan = loans(:one)
    assert_no_changes -> { loan.reload.returned_on } do
      patch close_loan_url(loan)
    end
    follow_redirect!
    assert_select "div.alert.error", /già chiuso/
  end

  test "create con lettore vuoto deve dare errore" do
    assert_no_difference("Loan.count") {
      post loans_url, params: valid_params(member_id: nil)
    }
    assert_response :unprocessable_content
    assert_select "small.error", /deve esistere/
  end

  test "create con copia vuoto deve dare errore" do
    assert_no_difference("Loan.count") {
      post loans_url, params: valid_params(book_copy_id: nil)
    }
    assert_response :unprocessable_content
    assert_select "small.error", /deve esistere/
  end

  private

  def valid_params(**changes)
    { loan: { book_copy_id: book_copies(:no_lent).id, member_id: members(:harry).id,
              started_on: Date.current, due_on: Date.current + Loan::LOAN_PERIOD }.merge(changes) }
  end
end
