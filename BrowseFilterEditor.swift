import SwiftUI

struct BrowseFilterEditor: View {
    @Binding var selection: BrowseSelection
    let country: String
    let market: String
    let live: Bool
    @State private var draft: BrowseFilters
    @State private var editor: BrowseFilterMenu.Editor?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(selection: Binding<BrowseSelection>, country: String, market: String, live: Bool) {
        _selection = selection
        self.country = country
        self.market = market
        self.live = live
        _draft = State(initialValue: selection.wrappedValue.filters)
    }

    private var values: Binding<BrowseFilters> { live ? $selection.filters : $draft }
    private var filters: BrowseFilters { values.wrappedValue }
    private var media: FeaturedTitle.Kind { selection.category.kind }
    private var options: BrowseFilterMenu {
        BrowseFilterMenu(
            filters: values, editor: $editor, locale: locale, category: selection.category, country: country,
        )
    }

    var body: some View {
        NavigationStack {
            Group {
                if live {
                    form
                        .labeledContentStyle(InspectorFilterStyle())
                        .environment(\.filterMenuSpacing, 4)
                        .contentMargins(.top, 12, for: .scrollContent)
                        .contentMargins(.horizontal, 10, for: .scrollContent)
                } else {
                    form
                }
            }
            .menuIndicator(.hidden)
            .scrollContentBackground(live ? .hidden : .automatic)
            .safeAreaBar(edge: .top) {
                if live {
                    HStack {
                        Text("Filters", tableName: "Browse").font(.headline).accessibilityAddTraits(.isHeader)
                        Spacer()
                        reset
                    }
                    .padding(.horizontal, 20).padding(.vertical, 4)
                }
            }
            .background {
                if live { Color(.systemBackground).ignoresSafeArea() }
            }
            .navigationTitle(Text("Filters", tableName: "Browse"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !live {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .cancel) { dismiss() }.accessibilityIdentifier("browse.cancel")
                    }
                    ToolbarItem(placement: .topBarTrailing) { reset }
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !live {
                    Button {
                        selection.filters = draft
                        dismiss()
                    } label: {
                        Text("Show Results", tableName: "Browse").frame(maxWidth: 320)
                    }
                    .buttonStyle(.glassProminent).controlSize(.large)
                    .padding().frame(maxWidth: .infinity).background(.bar)
                    .accessibilityIdentifier("browse.apply")
                }
            }
            .sheet(item: $editor) { options.editorContent($0) }
        }
    }

    private var form: some View {
        Form {
            Section {
                genres(excluding: false)
                Menu { options.yearChoices } label: {
                    FilterMenuLabel {
                        row(Text("Year", tableName: "Browse"), filters.years.map(options.yearLabel))
                    }
                }
                button(Text("Streaming Services", tableName: "Streaming"), options.serviceLabel, .streaming)
                button(Text("Runtime", tableName: "Browse"), options.runtimeLabel, .runtime)
                button(Text("TMDb Rating", tableName: "Browse"), options.ratingLabel, .rating)
                votes
                sort
            }
            Section {
                genres(excluding: true)
                button(Text("Original Language", tableName: "Browse"), language, .language)
                lookup(.keyword, Text("Keywords", tableName: "BrowseLookup"), values.selectedKeywords)
                lookup(.company, Text("Production Companies", tableName: "BrowseLookup"), values.companyIDs)
                if media == .tv {
                    lookup(.network, Text("TV Networks", tableName: "BrowseLookup"), values.networkIDs)
                }
            } header: {
                Text("Content", tableName: "Browse")
            }
            AdvancedFilterSections(filters: values, media: media, country: country, market: market)
        }
    }

    private var reset: some View {
        Button { values.wrappedValue = BrowseFilters() } label: { Text("Reset", tableName: "Browse") }
            .disabled(!filters.isActive)
            .accessibilityIdentifier("browse.reset")
    }

    private var language: Text? {
        filters.originalLanguage.map { Text(locale.displayLanguage($0) ?? $0) }
    }

    private func button(_ title: Text, _ value: Text?, _ action: BrowseFilterMenu.Editor) -> some View {
        Button { editor = action } label: {
            HStack(spacing: live ? nil : 12) {
                row(title, value)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }.buttonStyle(.plain)
    }

    private func row(_ title: Text, _ value: Text?, fallback: Text = Text("Any", tableName: "Browse")) -> some View {
        LabeledContent {
            if let value {
                value.foregroundStyle(Color.accentColor).fontWeight(.medium)
            } else {
                fallback.foregroundStyle(Color(uiColor: .secondaryLabel))
            }
        } label: { title.foregroundStyle(Color.primary) }
            .contentShape(Rectangle())
    }

    private func lookup(_ kind: BrowseLookup.Kind, _ title: Text, _ ids: Binding<Set<Int>>) -> some View {
        NavigationLink {
            BrowseLookupPicker(kind: kind, selection: ids)
        } label: {
            let names = BrowseLookupPicker.selectedNames(kind, ids: ids.wrappedValue)
            row(title, names.isEmpty ? nil : Text(verbatim: names.formatted(.list(type: .or).locale(locale))))
        }
        .task(id: ids.wrappedValue) {
            if kind == .network { await BrowseLookupPicker.resolveNetworks(ids.wrappedValue) }
        }
    }

    private var votes: some View {
        Menu {
            Picker(selection: values.selectedVotes) {
                Text("Any", tableName: "Browse").tag(0)
                ForEach(BrowseFilters.voteChoices, id: \.self) { votes in
                    Text(votes, format: .number).tag(votes)
                }
            } label: { Text("Minimum Votes", tableName: "Browse") }
        } label: {
            FilterMenuLabel {
                row(Text("Minimum Votes", tableName: "Browse"),
                    filters.selectedVotes > 0 ? Text(filters.selectedVotes, format: .number) : nil)
            }
        }
    }

    private var sort: some View {
        Menu { options.sortChoices } label: {
            FilterMenuLabel {
                row(Text("Sort By", tableName: "Browse"),
                    filters.sort == .defaultOrder ? nil : filters.sort.title(ascending: filters.ascending),
                    fallback: Text("Default", tableName: "Browse"))
            }
        }
    }

    private func genres(excluding: Bool) -> some View {
        let labels = GenreCatalog.labels(for: media)
        let sorted = labels.sorted { $0.value.localizedStandardCompare($1.value) == .orderedAscending }
        let selected = (excluding ? filters.excludedGenreIDs : filters.includedGenres) ?? []
        let title = excluding ? Text("Exclude Genres", tableName: "Browse") : Text("Genres", tableName: "Browse")
        return NavigationLink {
            GenreChoices(filters: values, excluding: excluding, sorted: sorted)
                .navigationTitle(title)
        } label: {
            let names = selected.compactMap { labels[$0] }
            let summary = names.formatted(.list(type: excluding ? .and : .or).locale(locale))
            row(title, names.isEmpty ? nil : Text(verbatim: summary),
                fallback: excluding ? Text("None", tableName: "Browse") : Text("Any", tableName: "Browse"))
        }
        .accessibilityIdentifier(excluding ? "filters.excludeGenres" : "filters.genres")
    }
}

private struct GenreChoices: View {
    @Binding var filters: BrowseFilters
    let excluding: Bool
    let sorted: [(key: Int, value: String)]

    var body: some View {
        let selected = (excluding ? filters.excludedGenreIDs : filters.includedGenres) ?? []
        List {
            Section {
                ForEach(sorted, id: \.key) { id, name in
                    let checked = selected.contains(id)
                    Button {
                        filters.toggleGenre(id, excluding: excluding)
                    } label: {
                        HStack {
                            Text(verbatim: name).foregroundStyle(.primary)
                            Spacer()
                            if checked { Image(systemName: "checkmark").foregroundStyle(Color.accentColor) }
                        }.contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(checked ? .isSelected : [])
                }
            } footer: {
                if !excluding { Text("Matches any selected genre.", tableName: "Browse") }
            }
        }
    }
}

private struct InspectorFilterStyle: LabeledContentStyle {
    @ScaledMetric private var labelWidth = 174.0

    func makeBody(configuration: Configuration) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                configuration.label.frame(width: labelWidth, alignment: .leading)
                configuration.content
            }
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                configuration.label
                Spacer(minLength: 16)
                configuration.content
            }
            VStack(alignment: .leading, spacing: 4) {
                configuration.label
                configuration.content
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .multilineTextAlignment(.leading)
        .contentShape(Rectangle())
    }
}

private extension EnvironmentValues {
    @Entry var filterMenuSpacing: CGFloat = 12
}

struct FilterMenuLabel<Content: View>: View {
    @Environment(\.filterMenuSpacing) private var spacing
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: spacing) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.up.chevron.down")
                .font(.caption2.bold())
                .foregroundStyle(Color(uiColor: .secondaryLabel))
                .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }
}
