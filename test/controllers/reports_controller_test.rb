require "test_helper"

class ReportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "index: senza login si viene rimandati al login" do
    sign_out
    get reports_url
    assert_redirected_to new_session_url
  end

  test "on-loan: senza login si viene rimandati al login" do
    sign_out
    get on_loan_reports_url
    assert_redirected_to new_session_url
  end

  test "available: senza login si viene rimandati al login" do
    sign_out
    get available_reports_url
    assert_redirected_to new_session_url
  end

  test "richiesta pagina index ritorna successo" do
    get reports_url
    assert_response :success
  end

  test "richiesta report available ritorna successo" do
    get available_reports_url
    assert_response :success
  end

  test "richiesta report on_loan ritorna successo" do
    get on_loan_reports_url
    assert_response :success
  end

  test "onloan: prestiti chiusi non compaiono" do
    get on_loan_reports_url
    assert_not_select "tbody tr", text: /XPXABUWQ/ # unico prestito chiuso
  end

  test "onloan: ordine di default crescente" do
    get on_loan_reports_url
    inventory_codes = css_select("#loans tbody tr td.mono").map { |td| td.text.strip }
    assert_equal inventory_codes, ascending_ordered_open_loans
  end

  test "onloan: prestiti in ordine decrescente" do
    get on_loan_reports_url, params: { dir: :desc }
    inventory_codes = css_select("#loans tbody tr td.mono").map { |td| td.text.strip }
    assert_equal inventory_codes, ascending_ordered_open_loans.reverse
  end

  test "onloan: parametro ordinamento non valido viene convertito in asc" do
    get on_loan_reports_url, params: { dir: "foo" }
    inventory_codes = css_select("#loans tbody tr td.mono").map { |td| td.text.strip }
    assert_equal inventory_codes, ascending_ordered_open_loans
  end

  test "onloan: mantiene la selezione dell'ordine" do
    get on_loan_reports_url, params: { dir: :asc }
    assert_select "select[name=dir] option[selected][value=?]", "asc"

    get on_loan_reports_url, params: { dir: :desc }
    assert_select "select[name=dir] option[selected][value=?]", "desc"
  end

  test "onloan: il pulsante ripristina resetta l'ordinamento" do
    get on_loan_reports_url, params: { dir: :desc }

    assert_select "a[href=?]", on_loan_reports_path, text: "Azzera"

    link = css_select("a").find { |a| a.text == "Azzera" }["href"]
    get link

    inventory_codes = css_select("#loans tbody tr td.mono").map { |td| td.text.strip }
    assert_equal inventory_codes, ascending_ordered_open_loans

    assert_not_select "select[name=dir] option[selected]"
  end

  test "onloan: stat open mostra il numero di prestiti aperti" do
    get on_loan_reports_url
    assert_select "#open .stat-value", text: "4"
  end

  test "onloan: stat overdue mostra il numero di prestiti scaduti" do
    get on_loan_reports_url
    assert_select "#overdue .stat-value", text: "1"
  end

  test "onloan: stat due_in_three_days mostra il numero di prestiti in scadenza in tre giorni" do
    get on_loan_reports_url
    assert_select "#due_in_three_days .stat-value", text: "1"
  end

  test "onloan: stat ongoing mostra il numero di prestiti in corso non con scadenza in tre giorni e non scaduti" do
    get on_loan_reports_url
    assert_select "#ongoing .stat-value", text: "2"
  end

  test "available: mostra solo libri disponibili" do
    # creazione al volo di un libro senza copie disponibili perché in prestito => non deve comparire nella lista
    book = Book.create!(title: "Lorem ipsum", isbn: "9781234567899", author: "Mario Rouge", publication_year: 2025, category: "Commedia")
    book_copy = BookCopy.create!(book: book, inventory_code: "XXX11Y", location: "Scaffale 10")
    Loan.create!(book_copy: book_copy, member: members(:one), started_on: Date.current - 10, due_on: Date.current + 20)

    get available_reports_url

    assert_select "tbody tr", 2

    # Harry Potter - L'ordine della Fenice
    assert_select "tbody tr", text: /#{Regexp.escape(books(:one).title)}/ do
      assert_select "td.nowrap", text: "1 di 3"
    end

    # La città delle ossa
    assert_select "tbody tr", text: /#{Regexp.escape(books(:two).title)}/ do
      assert_select "td.nowrap", text: "1 di 3"
    end

    # Libertà
    assert_not_select "tbody tr", text: /#{Regexp.escape(books(:no_copy_book).title)}/

    # Nuovo libro
    assert_not_select "tbody tr", text: /#{Regexp.escape(book.title)}/
  end

  private

  def ascending_ordered_open_loans
    # rispettivamente con scadenze in [-10gg +2gg +20gg +30gg]
    [ "INV-0003", "INV-0005", "INV-0004", "4PPRMHHB" ]
  end
end
